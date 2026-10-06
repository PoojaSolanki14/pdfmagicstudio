import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import '../../files/domain/library_file.dart';
import '../../files/domain/library_repository.dart';
import '../../files/providers/library_providers.dart';
import '../data/cloud_cache_store.dart';
import '../data/google_drive_repository.dart';
import '../domain/cloud_browser_state.dart';
import '../domain/cloud_entry.dart';
import '../domain/cloud_storage_repository.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<CloudCacheStore> cloudCacheStoreProvider =
    Provider<CloudCacheStore>(
      (Ref ref) => CloudCacheStore(ref.watch(isarServiceProvider)),
      name: 'cloudCacheStore',
    );

final Provider<GoogleDriveRepository>
googleDriveRepositoryProvider = Provider<GoogleDriveRepository>((Ref ref) {
  final GoogleDriveRepository repository = GoogleDriveRepository(
    cache: ref.watch(cloudCacheStoreProvider),
  );
  // The HTTP client inside holds a connection pool; disposing it here rather
  // than leaking it for the life of the app is the same arrangement
  // `conversionApiClientProvider` has.
  ref.onDispose(repository.close);
  return repository;
}, name: 'googleDriveRepository');

/// The backend for one provider, or null when this app cannot talk to it.
///
/// Null is not an error state — it is the answer for Dropbox, OneDrive, Box and
/// WebDAV, which the domain describes and this phase does not implement. The
/// grid renders those rows as unavailable with the reason, rather than hiding
/// them: someone looking for the Dropbox button should be told where it is,
/// not left to conclude they have missed it.
///
/// Family provider types are not exported by Riverpod, so this declaration
/// relies on inference rather than an explicit annotation, as
/// `libraryListingProvider` does.
final cloudStorageRepositoryProvider =
    Provider.family<CloudStorageRepository?, CloudProvider>(
      (Ref ref, CloudProvider provider) => switch (provider) {
        CloudProvider.googleDrive => ref.watch(googleDriveRepositoryProvider),
        CloudProvider.dropbox ||
        CloudProvider.oneDrive ||
        CloudProvider.iCloud ||
        CloudProvider.box ||
        CloudProvider.webDav => null,
      },
      name: 'cloudStorageRepository',
    );

/// Backends this build of the app can actually browse.
///
/// A provider rather than a constant so a test can substitute one, and so the
/// question stays answerable without a booted app: it reads only compile-time
/// configuration, which is what lets the import screen decide what to render
/// before any service exists.
final Provider<List<CloudProviderInfo>> browsableCloudProvidersProvider =
    Provider<List<CloudProviderInfo>>(
      (Ref ref) => CloudProviderInfo.values
          .where(
            (CloudProviderInfo info) =>
                info.isConfigured && isImplemented(info.provider),
          )
          .toList(growable: false),
      name: 'browsableCloudProviders',
    );

/// Whether a backend has an implementation in this release, independent of
/// whether it has credentials.
///
/// Kept separate from [CloudProviderInfo.isConfigured] because the two answer
/// different questions and a user needs both: "this build was not given a
/// Dropbox app id" and "this app does not speak Dropbox yet" call for different
/// things from whoever reads them.
bool isImplemented(CloudProvider provider) =>
    provider == CloudProvider.googleDrive;

// ---------------------------------------------------------------------------
// Browsing
// ---------------------------------------------------------------------------

/// Drives the cloud file browser.
///
/// **Cache first, network always.** Opening a folder paints whatever the cache
/// holds for it immediately and *then* asks the provider, rather than choosing
/// between the two. A listing from disk is up to a session old and the browser
/// says so; a listing from the network takes a second or two on a mobile
/// connection, and staring at a spinner for that long — every time — to avoid
/// briefly showing a file that has since been renamed is a poor trade.
///
/// **A network failure does not clear the screen.** If the fetch fails with rows
/// already showing, the rows stay and the error appears above them. The
/// alternative — replacing a usable list with a full-screen error — takes
/// something away from a user who has lost their connection, at exactly the
/// moment they can least afford it.
///
/// **Downloading is not importing.** [import] fetches bytes to a scratch file,
/// copies them into app storage, and then hands the result to
/// `LibraryRepository.import` like any other file. Going through the same door
/// is what gets a cloud document the same page count, encryption check and
/// thumbnail that a locally-picked one gets.
class CloudBrowserController extends Notifier<CloudBrowserState> {
  @override
  CloudBrowserState build() =>
      const CloudBrowserState(provider: CloudProvider.googleDrive);

  /// Incremented whenever the browser moves somewhere else. A listing that
  /// arrives after the user has navigated on belongs to a folder they are no
  /// longer looking at, and writing it would be a list that changes under them.
  int _generation = 0;

  CloudStorageRepository? get _repository =>
      ref.read(cloudStorageRepositoryProvider(state.provider));

  CloudCacheStore get _cache => ref.read(cloudCacheStoreProvider);

  // -------------------------------------------------------------------------
  // Session
  // -------------------------------------------------------------------------

  /// Points the browser at [provider] and tries to pick up a previous session.
  ///
  /// Silent by construction: [CloudStorageRepository.restoreSession] never shows
  /// UI, so this is safe to call from a build-time post-frame callback. Having
  /// no session to restore is an ordinary outcome, not a failure.
  Future<void> open(CloudProvider provider) async {
    final int generation = ++_generation;
    state = CloudBrowserState(
      provider: provider,
      connection: CloudConnection.restoring,
    );

    final CloudStorageRepository? repository = _repository;
    if (repository == null) {
      state = state.copyWith(connection: CloudConnection.disconnected);
      return;
    }

    final Result<CloudAccount?> restored = await repository.restoreSession();
    if (generation != _generation) return;

    final CloudAccount? account = restored.valueOrNull;
    if (account == null) {
      state = state.copyWith(connection: CloudConnection.disconnected);
      return;
    }

    state = state.copyWith(
      connection: CloudConnection.connected,
      account: account,
    );
    await _load(state.path);
  }

  /// Runs the provider's consent flow. Interactive — only call it from a
  /// gesture handler.
  Future<void> connect() async {
    final CloudStorageRepository? repository = _repository;
    if (repository == null || state.connection == CloudConnection.connecting) {
      return;
    }

    final int generation = ++_generation;
    state = state.copyWith(
      connection: CloudConnection.connecting,
      clearFailure: true,
    );

    final Result<CloudAccount> result = await repository.connect();
    if (generation != _generation) return;

    await result.fold(
      onSuccess: (CloudAccount account) async {
        state = state.copyWith(
          connection: CloudConnection.connected,
          account: account,
        );
        await _load(state.path);
      },
      onFailure: (Failure failure) async {
        state = state.copyWith(
          connection: CloudConnection.disconnected,
          // Backing out of a consent screen is a decision, not an error. Showing
          // "sign-in failed" for it would be telling the user they got something
          // wrong when they did exactly what they meant to.
          failure: failure is CancelledFailure ? null : failure,
          clearFailure: failure is CancelledFailure,
        );
      },
    );
  }

  Future<void> disconnect() async {
    final CloudStorageRepository? repository = _repository;
    if (repository == null) return;

    final CloudProvider provider = state.provider;
    _generation++;
    await repository.disconnect();

    state = CloudBrowserState(
      provider: provider,
      connection: CloudConnection.disconnected,
    );
  }

  // -------------------------------------------------------------------------
  // Navigation
  // -------------------------------------------------------------------------

  Future<void> enter(CloudEntry folder) {
    if (!folder.isFolder) return Future<void>.value();
    return _load(state.pathInto(folder));
  }

  /// Jumps to a breadcrumb. Also the way out of a search: index 0 is the root.
  Future<void> goTo(int index) => _load(state.pathUpTo(index));

  Future<void> goUp() {
    if (state.isAtRoot) return Future<void>.value();
    return _load(state.pathUpTo(state.path.length - 2));
  }

  /// Re-fetches the current folder, skipping the cache.
  Future<void> refresh() {
    if (state.isSearching) return search(state.searchTerm);
    return _load(state.path, useCache: false);
  }

  Future<void> search(String term) async {
    final String query = term.trim();
    if (query.isEmpty) {
      state = state.copyWith(searchTerm: '');
      return _load(state.path);
    }

    final CloudStorageRepository? repository = _repository;
    if (repository == null) return;

    final int generation = ++_generation;
    state = state.copyWith(
      searchTerm: query,
      listing: CloudListing.empty,
      isLoading: true,
      clearFailure: true,
    );

    final Result<CloudListing> result = await repository.search(query);
    if (generation != _generation) return;

    // Search results are deliberately not cached. They span folders, so there is
    // no folder to key them against, and a cached result set for "report" would
    // be indistinguishable from a folder that happens to contain those files.
    state = result.fold(
      onSuccess: (CloudListing listing) =>
          state.copyWith(listing: listing, isLoading: false),
      onFailure: (Failure failure) =>
          state.copyWith(isLoading: false, failure: failure),
    );
  }

  /// Appends the next page of the current listing.
  Future<void> loadMore() async {
    if (!state.canLoadMore) return;

    final CloudStorageRepository? repository = _repository;
    final String? token = state.listing.nextPageToken;
    if (repository == null || token == null) return;

    final int generation = _generation;
    state = state.copyWith(isLoadingMore: true);

    final Result<CloudListing> result = state.isSearching
        ? await repository.search(state.searchTerm, pageToken: token)
        : await repository.list(folderId: state.folderId, pageToken: token);

    if (generation != _generation) return;

    await result.fold(
      onSuccess: (CloudListing next) async {
        final CloudListing merged = state.listing.followedBy(next);
        state = state.copyWith(listing: merged, isLoadingMore: false);
        // Cached only once the whole folder has been paged through — a cache
        // holding the first hundred of four hundred files would claim, next
        // time, that the folder has a hundred files in it.
        if (!state.isSearching && !merged.hasMore) {
          await _cache.saveListing(
            state.provider,
            merged.entries,
            folderId: state.folderId,
          );
        }
      },
      onFailure: (Failure failure) async {
        state = state.copyWith(isLoadingMore: false, failure: failure);
      },
    );
  }

  Future<void> _load(List<CloudCrumb> path, {bool useCache = true}) async {
    final CloudStorageRepository? repository = _repository;
    if (repository == null) return;

    final int generation = ++_generation;
    final String? folderId = path.last.remoteId;

    state = state.copyWith(
      path: path,
      searchTerm: '',
      listing: CloudListing.empty,
      isLoading: true,
      isLoadingMore: false,
      clearFailure: true,
    );

    if (useCache) {
      final CloudListing? cached = await _cache.listing(
        state.provider,
        folderId: folderId,
      );
      if (generation != _generation) return;
      if (cached != null) {
        // Not `isLoading: false` by accident: the rows are real and readable, so
        // the spinner goes. The list says it is showing what was here last time.
        state = state.copyWith(listing: cached, isLoading: false);
      }
    }

    final Result<CloudListing> result = await repository.list(
      folderId: folderId,
    );
    if (generation != _generation) return;

    await result.fold(
      onSuccess: (CloudListing listing) async {
        state = state.copyWith(listing: listing, isLoading: false);
        if (!listing.hasMore) {
          await _cache.saveListing(
            state.provider,
            listing.entries,
            folderId: folderId,
          );
        }
      },
      onFailure: (Failure failure) async {
        // Cached rows survive the failure. Replacing a usable list with an error
        // page takes something away from someone who has just lost signal.
        state = state.copyWith(isLoading: false, failure: failure);
      },
    );
  }

  // -------------------------------------------------------------------------
  // Import
  // -------------------------------------------------------------------------

  /// Downloads [entry] and adds it to the library.
  ///
  /// The download goes to a scratch file first. A transfer that fails partway
  /// therefore leaves nothing behind for the library to catalogue as a real
  /// document — which is the whole reason for the extra copy, and worth it: a
  /// truncated PDF that opens to an error is far more expensive to a user than
  /// one extra write of a file they are importing anyway.
  Future<Result<LibraryFile>> import(CloudEntry entry) async {
    final CloudStorageRepository? repository = _repository;
    if (repository == null) {
      return const Result<LibraryFile>.failure(
        ValidationFailure(
          message: 'This app cannot import from that provider yet.',
          code: 'cloud_provider_unavailable',
        ),
      );
    }

    if (!entry.isImportable) {
      return Result<LibraryFile>.failure(
        ValidationFailure(
          message: entry.isFolder
              ? 'That is a folder. Open it and choose a file.'
              : 'This app cannot open a .${entry.extension} file.',
          code: 'cloud_unsupported_type',
        ),
      );
    }

    if (state.isImporting(entry)) {
      return const Result<LibraryFile>.failure(
        ValidationFailure(
          message: 'That file is already downloading.',
          code: 'cloud_import_in_flight',
        ),
      );
    }

    _setImportProgress(entry.remoteId, entry.exportsAsPdf ? -1 : 0);

    final FileSystemService fileSystem = ref.read(fileSystemServiceProvider);
    final File scratch = fileSystem.tempFile(
      extension: '.${entry.importedExtension}',
      prefix: 'cloud',
    );

    try {
      final Result<File> downloaded = await repository.download(
        entry,
        scratch,
        onProgress: (JobProgress progress) =>
            _setImportProgress(entry.remoteId, progress.fraction),
      );

      final Failure? failure = downloaded.failureOrNull;
      if (failure != null) return Result<LibraryFile>.failure(failure);

      // Into app storage under the name it had remotely, with the export
      // extension where the remote name has none — a Google Doc called
      // "Minutes" becomes "Minutes.pdf" rather than an extensionless file the
      // OS cannot open.
      final File stored = await ref
          .read(fileImportServiceProvider)
          .materialise(
            downloaded.valueOrNull!,
            preferredName: entry.importedFileName,
          );

      final Result<LibraryFile> imported = await ref
          .read(libraryRepositoryProvider)
          .import(stored, origin: FileOriginHint.cloud);

      final LibraryFile? file = imported.valueOrNull;
      if (file != null) {
        await _cache.markImported(entry, file: stored, libraryFileId: file.id);
        state = state.copyWith(
          imported: <String>{...state.imported, entry.remoteId},
        );
      }

      return imported;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Cloud import of ${entry.name} failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<LibraryFile>.failure(
        UnknownFailure(cause: error, stackTrace: stackTrace),
      );
    } finally {
      await fileSystem.deleteQuietly(scratch);
      _clearImportProgress(entry.remoteId);
    }
  }

  void _setImportProgress(String remoteId, double fraction) {
    state = state.copyWith(
      importing: <String, double>{...state.importing, remoteId: fraction},
    );
  }

  void _clearImportProgress(String remoteId) {
    final Map<String, double> next = Map<String, double>.of(state.importing)
      ..remove(remoteId);
    state = state.copyWith(importing: next);
  }
}

final NotifierProvider<CloudBrowserController, CloudBrowserState>
cloudBrowserProvider =
    NotifierProvider<CloudBrowserController, CloudBrowserState>(
      CloudBrowserController.new,
      name: 'cloudBrowser',
    );
