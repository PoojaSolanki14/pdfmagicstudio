import 'dart:async';
import 'dart:io';

import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../domain/scan_session.dart';
import 'scan_image_processor.dart';

/// Where the captured pages should come from.
enum CaptureSource { camera, gallery, either }

/// Drives the platform's own document scanner.
///
/// Android uses ML Kit Document Scanner and iOS uses VisionKit. Both do live
/// edge detection, perspective correction and auto-capture far better than
/// anything that could be written against a raw camera preview here — and both
/// are the scanner UI users already know from Google Drive and Notes.
///
/// The cost is that the capture UI is not ours to style, and on Android the
/// scanner is delivered by Play Services. That is not a new requirement for
/// this app, which already depends on Play Services for Firebase and Google
/// sign-in, but it does mean the tool has to fail gracefully on a device
/// without it — see [_mapScannerError].
class DocumentScannerService {
  DocumentScannerService(this._fileSystem, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final FileSystemService _fileSystem;
  final Uuid _uuid;

  /// Opens the scanner and returns the pages the user kept.
  ///
  /// An empty list means they backed out, which is not a failure — the same
  /// convention the file picker uses.
  Future<Result<List<ScannedPage>>> capture({
    CaptureSource source = CaptureSource.camera,
    int maxPages = 50,
  }) async {
    try {
      final List<String>? captured = await CunningDocumentScanner.getPictures(
        noOfPages: maxPages,
        scannerSource: switch (source) {
          CaptureSource.camera => ScannerSource.camera,
          CaptureSource.gallery => ScannerSource.gallery,
          CaptureSource.either => ScannerSource.cameraAndGallery,
        },
      );

      if (captured == null || captured.isEmpty) {
        return const Result<List<ScannedPage>>.success(<ScannedPage>[]);
      }

      // The scanner writes into its own cache, which the OS may clear at any
      // moment and which `cleanCache` empties. Everything is copied into the
      // app's scratch space before a session is allowed to reference it.
      final List<ScannedPage> pages = <ScannedPage>[];
      for (final String path in captured) {
        final File? adopted = await _adopt(File(path));
        if (adopted == null) continue;
        pages.add(ScannedPage(id: _uuid.v4(), originalPath: adopted.path));
      }

      unawaited(_cleanScannerCache());

      if (pages.isEmpty) {
        return const Result<List<ScannedPage>>.failure(
          StorageFailure(
            message: 'The scan could not be saved. Check your free space.',
          ),
        );
      }

      return Result<List<ScannedPage>>.success(pages);
    } on CunningDocumentScannerException catch (error, stackTrace) {
      return Result<List<ScannedPage>>.failure(
        _mapScannerError(error, stackTrace),
      );
    } on PlatformException catch (error, stackTrace) {
      AppLogger.warn(
        'Document scanner failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<List<ScannedPage>>.failure(
        _mapPlatformError(error, stackTrace),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Document scanner threw',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<List<ScannedPage>>.failure(
        ErrorMapper.map(error, stackTrace),
      );
    }
  }

  /// Renders [page] with its current filter and rotation.
  ///
  /// Returns the page unchanged when nothing needs doing, and returns it with
  /// the filter reset to `original` when the render fails — a page that will
  /// not process is still a page, and dropping it would lose the capture.
  Future<ScannedPage> render(ScannedPage page) async {
    if (!page.needsRender) {
      return page.processedPath == null
          ? page
          : page.copyWith(clearProcessed: true);
    }

    final String extension = page.filter == ScanFilter.mono ? '.png' : '.jpg';
    final File target = _fileSystem.tempFile(
      extension: extension,
      prefix: 'scan_${page.id}_${page.filter.name}_${page.quarterTurns}',
    );

    final String? written = await compute(
      runEnhanceJob,
      EnhanceRequest(
        sourcePath: page.originalPath,
        outputPath: target.path,
        filter: page.filter,
        quarterTurns: page.quarterTurns,
      ),
      debugLabel: 'scan-enhance',
    );

    if (written == null) {
      AppLogger.warn('Could not render page ${page.id}; keeping the original');
      return page.copyWith(
        filter: ScanFilter.original,
        quarterTurns: 0,
        clearProcessed: true,
      );
    }

    // The previous render is now unreachable; leaving it would grow the cache
    // by one full-resolution image per filter tap.
    if (page.processedPath != null && page.processedPath != written) {
      await _fileSystem.deleteQuietly(File(page.processedPath!));
    }

    return page.copyWith(processedPath: written);
  }

  /// Deletes everything a session created. Called when the user discards.
  Future<void> discard(ScanSession session) async {
    for (final ScannedPage page in session.pages) {
      await _fileSystem.deleteQuietly(File(page.originalPath));
      if (page.processedPath != null) {
        await _fileSystem.deleteQuietly(File(page.processedPath!));
      }
    }
  }

  /// Copies a scanner output into app scratch space.
  Future<File?> _adopt(File captured) async {
    try {
      if (!captured.existsSync()) return null;
      final File target = _fileSystem.tempFile(
        extension: p.extension(captured.path).isEmpty
            ? '.jpg'
            : p.extension(captured.path),
        prefix: 'capture',
      );
      return await captured.copy(target.path);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not adopt capture ${captured.path}',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> _cleanScannerCache() async {
    try {
      await CunningDocumentScanner.cleanCache();
    } catch (_) {
      // Best effort. The OS clears this directory anyway.
    }
  }

  static Failure _mapScannerError(
    CunningDocumentScannerException error,
    StackTrace stackTrace,
  ) {
    if (error.code == 'permission_denied') {
      return PermissionFailure(
        message: 'Camera access is needed to scan documents.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    return StorageFailure(
      message: 'The scanner could not start.',
      code: 'scanner_unavailable',
      cause: error,
      stackTrace: stackTrace,
    );
  }

  /// Android surfaces a missing or outdated Play Services scanner module as a
  /// generic platform error. Telling the user their document is at fault would
  /// be wrong; telling them the scanner is unavailable is at least actionable.
  static Failure _mapPlatformError(
    PlatformException error,
    StackTrace stackTrace,
  ) {
    final String code = error.code.toLowerCase();
    if (code.contains('cancel')) {
      return CancelledFailure(cause: error, stackTrace: stackTrace);
    }
    if (code.contains('permission')) {
      return PermissionFailure(
        message: 'Camera access is needed to scan documents.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    return StorageFailure(
      message:
          'The document scanner is not available on this device. You can still '
          'import photos and turn them into a PDF.',
      code: 'scanner_unavailable',
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
