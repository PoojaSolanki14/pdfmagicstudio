import 'dart:io';

import '../../../core/error/result.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import 'cloud_entry.dart';

/// Browsing and downloading from one remote provider.
///
/// One implementation per backend, chosen by `cloudStorageRepositoryProvider`.
/// Everything above this line works against the interface, so adding Dropbox is
/// a new file and a registry entry rather than a change to the browser.
///
/// **It downloads; it does not import.** A remote file becomes a library
/// document by going through `LibraryRepository.import` like every other file
/// in the app — this returns bytes on disk and stops there. Keeping the two
/// apart is what lets the import screen apply the same page-count read,
/// encryption check and thumbnail scheduling that a local file gets.
abstract interface class CloudStorageRepository {
  CloudProvider get provider;

  /// False when this build has no credentials for the backend. Checked before
  /// anything is offered, so the screen can say the capability is not part of
  /// this copy of the app rather than failing at the first request.
  bool get isConfigured;

  /// The connected account, or null when there is none.
  CloudAccount? get account;

  /// Runs the provider's sign-in and scope grant. Interactive by definition —
  /// only call it from a gesture handler.
  Future<Result<CloudAccount>> connect();

  /// Re-establishes a previous session without showing any UI.
  ///
  /// Returns a success holding null when there is nothing to restore, which is
  /// an ordinary outcome rather than a failure: a first run has no session and
  /// the browser should open on the connect prompt, not on an error.
  Future<Result<CloudAccount?>> restoreSession();

  Future<Result<void>> disconnect();

  /// Lists one page of [folderId], or of the provider's root when it is null.
  Future<Result<CloudListing>> list({String? folderId, String? pageToken});

  /// Searches the whole account by name.
  Future<Result<CloudListing>> search(String query, {String? pageToken});

  /// Downloads [entry] into [target].
  ///
  /// Streamed to disk rather than buffered: a scanned report is tens of
  /// megabytes and holding one whole in memory alongside whatever else the app
  /// is doing is how a download ends in an out-of-memory kill. A partial file is
  /// deleted rather than left for the library to catalogue as a real one.
  Future<Result<File>> download(
    CloudEntry entry,
    File target, {
    JobProgressCallback? onProgress,
  });
}
