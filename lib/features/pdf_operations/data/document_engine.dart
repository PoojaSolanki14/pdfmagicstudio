import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------
//
// Primitive and sendable, like every other engine request. The domain's
// `DocumentProtection` and `DocumentProperties` stay on the other side of the
// repository: they carry validation rules and display strings the isolate has
// no use for.

/// The engine's own vocabulary for a cipher, so the domain enum can change
/// names without touching the isolate.
enum EncryptionCipher { aes256, aes128, rc4x128 }

/// The engine's own vocabulary for a permission bit.
enum PermissionBit {
  printing,
  highQualityPrinting,
  copying,
  contentEditing,
  annotating,
  formFilling,
  assembling,
  accessibility,
}

/// Set the security of a document, or take it off.
@immutable
class ProtectRequest {
  const ProtectRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.openPassword,
    required this.ownerPassword,
    required this.cipher,
    required this.allowed,
    this.password,
    this.removeProtection = false,
  });

  /// Clears every password and restriction. The document must still be opened
  /// with [password] — you cannot decrypt what you cannot read.
  const ProtectRequest.remove({
    required this.sourcePath,
    required this.outputPath,
    required this.password,
  }) : openPassword = '',
       ownerPassword = '',
       cipher = EncryptionCipher.aes256,
       allowed = const <PermissionBit>[],
       removeProtection = true;

  final String sourcePath;
  final String outputPath;

  /// Required to open the result. Empty means no open password.
  final String openPassword;

  /// Required to change the result's security. Empty means none.
  final String ownerPassword;

  final EncryptionCipher cipher;

  /// What a reader with only [openPassword] may do.
  final List<PermissionBit> allowed;

  /// The *source* document's password, when it is already encrypted.
  final String? password;

  final bool removeProtection;
}

/// Replace the document's own properties.
///
/// Every field is written, including the empty ones — that is what makes this
/// usable for stripping an author's name rather than only for adding one.
@immutable
class PropertiesRequest {
  const PropertiesRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.title,
    required this.author,
    required this.subject,
    required this.keywords,
    this.password,
  });

  final String sourcePath;
  final String outputPath;
  final String title;
  final String author;
  final String subject;
  final String keywords;
  final String? password;
}

// ---------------------------------------------------------------------------
// Entry points
// ---------------------------------------------------------------------------

/// Encrypts a document, changes what it permits, or removes both.
///
/// All three are the same operation on the same dictionary, which is why they
/// share an entry point: `/Encrypt` either exists with a set of parameters or
/// does not exist at all, and modelling "protect", "set permissions" and
/// "unlock" as three engine paths would be three ways to write one structure.
///
/// **Why the whole file is rewritten.** Syncfusion saves a loaded document by
/// appending an incremental update — the original bytes stay at the front of
/// the file and the changes go on the end. For every other tool that is a
/// harmless implementation detail. Here it would be a defect with a security
/// label on it: unlocking a document would leave the encrypted original inside
/// the "unlocked" file, and protecting one would leave the *unencrypted*
/// original inside the protected one. `incrementalUpdate = false` forces a
/// clean rewrite so the output contains only what it claims to.
EngineOutcome runProtectJob(IsolateJob<ProtectRequest> job) {
  final ProtectRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  PdfDocument? document;
  try {
    job.report(const JobProgress(fraction: 0.15, label: 'Opening document'));
    document = openPdf(file, request.password);

    final int pageCount = document.pages.count;
    document.fileStructure.incrementalUpdate = false;

    job.report(
      JobProgress(
        fraction: 0.5,
        label: request.removeProtection
            ? 'Removing protection'
            : 'Applying encryption',
      ),
    );

    final PdfSecurity security = document.security;

    // Order matters. `permissions.clear()` resets the flag list to "none",
    // which is what lets the library decide the document needs no `/Encrypt`
    // at all once the passwords are empty too — the encryptor treats an empty
    // password set *and* an empty flag set as "not encrypted". Clearing first
    // also means the flags below start from a known state rather than from
    // whatever the source document happened to carry.
    security.permissions.clear();

    if (request.removeProtection) {
      security
        ..userPassword = ''
        ..ownerPassword = '';
    } else {
      security
        ..algorithm = _cipherFor(request.cipher)
        ..userPassword = request.openPassword
        ..ownerPassword = request.ownerPassword;

      if (request.allowed.isNotEmpty) {
        security.permissions.addAll(
          request.allowed.map(_flagFor).toList(growable: false),
        );
      }
    }

    job.report(const JobProgress(fraction: 0.75, label: 'Saving'));
    return writeLoadedPdf(document, request.outputPath, pageCount: pageCount);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    document?.dispose();
  }
}

/// Rewrites the document's title, author, subject and keywords.
///
/// The same full-rewrite rule as [runProtectJob], for the same reason in a
/// milder form: someone removing their name from a document has not removed it
/// if the previous value is still sitting in the file's earlier revision.
///
/// Producer and creator are left alone. They record what software made the
/// file, and overwriting them with this app's name would be a small lie in a
/// field people use to work out where a document came from.
EngineOutcome runPropertiesJob(IsolateJob<PropertiesRequest> job) {
  final PropertiesRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  PdfDocument? document;
  try {
    job.report(const JobProgress(fraction: 0.2, label: 'Opening document'));
    document = openPdf(file, request.password);

    final int pageCount = document.pages.count;
    document.fileStructure.incrementalUpdate = false;

    job.report(const JobProgress(fraction: 0.6, label: 'Updating properties'));

    document.documentInformation
      ..title = request.title
      ..author = request.author
      ..subject = request.subject
      ..keywords = request.keywords
      ..modificationDate = DateTime.now();

    job.report(const JobProgress(fraction: 0.8, label: 'Saving'));
    return writeLoadedPdf(document, request.outputPath, pageCount: pageCount);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    document?.dispose();
  }
}

// ---------------------------------------------------------------------------
// Mapping
// ---------------------------------------------------------------------------

PdfEncryptionAlgorithm _cipherFor(EncryptionCipher cipher) => switch (cipher) {
  EncryptionCipher.aes256 => PdfEncryptionAlgorithm.aesx256Bit,
  EncryptionCipher.aes128 => PdfEncryptionAlgorithm.aesx128Bit,
  EncryptionCipher.rc4x128 => PdfEncryptionAlgorithm.rc4x128Bit,
};

PdfPermissionsFlags _flagFor(PermissionBit bit) => switch (bit) {
  PermissionBit.printing => PdfPermissionsFlags.print,
  PermissionBit.highQualityPrinting => PdfPermissionsFlags.fullQualityPrint,
  PermissionBit.copying => PdfPermissionsFlags.copyContent,
  PermissionBit.contentEditing => PdfPermissionsFlags.editContent,
  PermissionBit.annotating => PdfPermissionsFlags.editAnnotations,
  PermissionBit.formFilling => PdfPermissionsFlags.fillFields,
  PermissionBit.assembling => PdfPermissionsFlags.assembleDocument,
  PermissionBit.accessibility => PdfPermissionsFlags.accessibilityCopyContent,
};
