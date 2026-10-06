import 'dart:io';

import '../../../core/error/result.dart';
import '../../files/domain/library_file.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import 'backup.dart';

/// The cloud side of library backup.
///
/// One document is two things here — a metadata row and a blob of bytes — and
/// the interface keeps them separate because they fail separately. A metadata
/// write that lands while the upload does not must leave the document visibly
/// *not* backed up rather than listed as restorable, which is why
/// [BackupItem.hasBytes] exists and why [upload] writes the row only after the
/// bytes are safely up.
///
/// Every method is scoped to the signed-in account by the implementation. There
/// is no uid parameter, because a caller able to pass one is a caller able to
/// pass the wrong one.
abstract interface class BackupRepository {
  /// False when this build has no Firebase project, or when the session is
  /// anonymous. An anonymous uid is real but disposable — it does not survive a
  /// reinstall, so backing up to it would promise a restore that cannot happen.
  bool get isConfigured;

  /// Everything the account has backed up.
  Future<Result<List<BackupItem>>> manifest();

  /// Sends [file]'s bytes and then its metadata row.
  ///
  /// Idempotent in the content hash: re-uploading identical bytes overwrites
  /// one object rather than accumulating copies.
  Future<Result<BackupItem>> upload(
    LibraryFile file, {
    required String contentHash,
    BackupMetadata metadata = const BackupMetadata(),
    JobProgressCallback? onProgress,
  });

  /// Streams [item]'s bytes into [target].
  Future<Result<File>> download(
    BackupItem item,
    File target, {
    JobProgressCallback? onProgress,
  });

  /// Writes merged metadata for a document whose bytes are already up.
  Future<Result<void>> writeMetadata(
    String contentHash,
    BackupMetadata metadata,
  );

  /// Removes one document's row and its bytes.
  Future<Result<void>> remove(String contentHash);

  /// Removes everything the account has backed up. Used by "Delete backup",
  /// which is the only way anything leaves cloud storage — a sync pass never
  /// deletes, because a document missing from one device is far more often a
  /// device that has not synced than a deliberate removal.
  Future<Result<void>> removeAll();

  /// How much the account is using, for the storage readout.
  Future<Result<BackupQuota>> quota();
}
