import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/library_file.dart';

/// What a single inspection pass learned about a PDF.
@immutable
class PdfInspection {
  const PdfInspection({
    required this.pageCount,
    required this.isEncrypted,
    required this.metadata,
    this.needsPassword = false,
  });

  /// An encrypted document whose contents could not be read at all. Page count
  /// is unknown, but the record is still worth keeping so the user can see the
  /// file and be prompted for a password when they open it.
  const PdfInspection.locked()
    : pageCount = null,
      isEncrypted = true,
      needsPassword = true,
      metadata = null;

  final int? pageCount;
  final bool isEncrypted;
  final bool needsPassword;
  final PdfMetadata? metadata;
}

/// Argument bundle for the isolate entry point below.
///
/// Isolate messages must be sendable: a `File` is not, so the path travels
/// instead and the isolate opens its own handle.
@immutable
class _InspectRequest {
  const _InspectRequest(this.path, this.password);

  final String path;
  final String? password;
}

/// Reads structural facts out of a PDF.
///
/// Parsing runs on a background isolate. Syncfusion's parser walks the whole
/// cross-reference table on open, which on a large or damaged document is
/// hundreds of milliseconds to several seconds — long enough to drop frames
/// during an import of a dozen files, and long enough to trip Android's ANR
/// watchdog on the worst of them.
abstract final class PdfInspector {
  /// Inspects the PDF at [file].
  ///
  /// Throws [PdfPasswordFailure] when the document is encrypted and [password]
  /// is absent or wrong, and [PdfFailure] when it cannot be parsed at all.
  static Future<PdfInspection> inspect(File file, {String? password}) async {
    if (!file.existsSync()) {
      throw const StorageFailure(message: 'That file no longer exists.');
    }

    try {
      return await compute(
        _inspectInIsolate,
        _InspectRequest(file.path, password),
        debugLabel: 'pdf-inspect',
      );
    } on PdfPasswordFailure {
      rethrow;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not inspect ${file.path}',
        error: error,
        stackTrace: stackTrace,
      );
      throw PdfFailure(cause: error, stackTrace: stackTrace);
    }
  }

  /// Inspects without throwing, for the import path where an unreadable file
  /// should still be catalogued rather than rejected outright.
  static Future<PdfInspection?> tryInspect(
    File file, {
    String? password,
  }) async {
    try {
      return await inspect(file, password: password);
    } on PdfPasswordFailure {
      return const PdfInspection.locked();
    } catch (_) {
      return null;
    }
  }
}

/// Runs on a background isolate. Must be a top-level function.
PdfInspection _inspectInIsolate(_InspectRequest request) {
  final Uint8List bytes = File(request.path).readAsBytesSync();

  PdfDocument? document;
  try {
    document = request.password == null
        ? PdfDocument(inputBytes: bytes)
        : PdfDocument(inputBytes: bytes, password: request.password);

    final PdfDocumentInformation info = document.documentInformation;

    return PdfInspection(
      pageCount: document.pages.count,
      // `security.userPassword` is non-empty only when the document was opened
      // with one, so encryption is inferred from the parse having required it.
      isEncrypted: request.password != null && request.password!.isNotEmpty,
      metadata: PdfMetadata(
        title: _clean(info.title),
        author: _clean(info.author),
        subject: _clean(info.subject),
        keywords: _clean(info.keywords),
        producer: _clean(info.producer),
        creator: _clean(info.creator),
        createdAt: info.creationDate,
        modifiedAt: info.modificationDate,
      ),
    );
  } catch (error) {
    // Syncfusion signals a wrong or missing password through the message rather
    // than a dedicated type, so the string is the only discriminator available.
    final String message = error.toString().toLowerCase();
    if (message.contains('password') ||
        message.contains('encrypted') ||
        message.contains('cannot be opened')) {
      throw const PdfPasswordFailure();
    }
    rethrow;
  } finally {
    document?.dispose();
  }
}

/// Trims a metadata string and collapses an empty one to null, so the UI does
/// not have to distinguish `null` from `''` from `'   '`.
String? _clean(String? value) {
  final String trimmed = (value ?? '').trim();
  return trimmed.isEmpty ? null : trimmed;
}
