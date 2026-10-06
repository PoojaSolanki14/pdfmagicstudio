import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/preferences_service.dart';
import '../data/file_import_service.dart';
import '../data/isar_library_repository.dart';
import '../data/thumbnail_service.dart';
import '../domain/library_file.dart';
import '../domain/library_repository.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<ThumbnailService> thumbnailServiceProvider =
    Provider<ThumbnailService>(
      (Ref ref) => ThumbnailService(ref.watch(fileSystemServiceProvider)),
      name: 'thumbnailService',
    );

final Provider<FileImportService> fileImportServiceProvider =
    Provider<FileImportService>(
      (Ref ref) => FileImportService(ref.watch(fileSystemServiceProvider)),
      name: 'fileImportService',
    );

final Provider<LibraryRepository> libraryRepositoryProvider =
    Provider<LibraryRepository>(
      (Ref ref) => IsarLibraryRepository(
        isarService: ref.watch(isarServiceProvider),
        fileSystem: ref.watch(fileSystemServiceProvider),
        thumbnails: ref.watch(thumbnailServiceProvider),
      ),
      name: 'libraryRepository',
    );

// ---------------------------------------------------------------------------
// Query state
// ---------------------------------------------------------------------------

/// The Files tab's current filter, sort, search term and view mode.
///
/// Sort and view mode persist; the filter and the search term do not, because
/// reopening the app into someone else's half-typed search is disorienting.
class LibraryQueryController extends Notifier<LibraryQuery> {
  @override
  LibraryQuery build() {
    final PreferencesService prefs = ref.read(preferencesServiceProvider);
    return LibraryQuery(
      sort: _sortFrom(prefs.getString(StorageKeys.defaultSortOrder)),
    );
  }

  void setFilter(LibraryFilter filter) =>
      state = state.copyWith(filter: filter);

  Future<void> setSort(LibrarySort sort) async {
    state = state.copyWith(sort: sort);
    await ref
        .read(preferencesServiceProvider)
        .setString(StorageKeys.defaultSortOrder, sort.name);
  }

  void setSearchTerm(String? term) {
    final String? normalised = (term ?? '').trim().isEmpty
        ? null
        : term!.trim();
    state = state.copyWith(
      searchTerm: normalised,
      clearSearch: normalised == null,
    );
  }

  void setTag(String? tag) =>
      state = state.copyWith(tag: tag, clearTag: tag == null);

  void clearFilters() => state = LibraryQuery(sort: state.sort);

  static LibrarySort _sortFrom(String? name) => LibrarySort.values.firstWhere(
    (LibrarySort s) => s.name == name,
    orElse: () => LibrarySort.recent,
  );
}

final NotifierProvider<LibraryQueryController, LibraryQuery>
libraryQueryProvider = NotifierProvider<LibraryQueryController, LibraryQuery>(
  LibraryQueryController.new,
  name: 'libraryQuery',
);

/// List/grid toggle, persisted.
class LibraryViewModeController extends Notifier<LibraryViewMode> {
  @override
  LibraryViewMode build() {
    final String? stored = ref
        .read(preferencesServiceProvider)
        .getString(StorageKeys.defaultViewMode);
    return stored == LibraryViewMode.grid.name
        ? LibraryViewMode.grid
        : LibraryViewMode.list;
  }

  Future<void> toggle() async {
    state = state == LibraryViewMode.list
        ? LibraryViewMode.grid
        : LibraryViewMode.list;
    await ref
        .read(preferencesServiceProvider)
        .setString(StorageKeys.defaultViewMode, state.name);
  }
}

final NotifierProvider<LibraryViewModeController, LibraryViewMode>
libraryViewModeProvider =
    NotifierProvider<LibraryViewModeController, LibraryViewMode>(
      LibraryViewModeController.new,
      name: 'libraryViewMode',
    );

// ---------------------------------------------------------------------------
// Listings
// ---------------------------------------------------------------------------

/// The list backing the Files tab. Re-emits whenever the library changes.
final StreamProvider<List<LibraryFile>> libraryFilesProvider =
    StreamProvider<List<LibraryFile>>((Ref ref) {
      final LibraryQuery query = ref.watch(libraryQueryProvider);
      return ref.watch(libraryRepositoryProvider).watch(query);
    }, name: 'libraryFiles');

/// A named listing, for the home dashboard's sections.
///
/// Family provider types (`StreamProviderFamily` and friends) are not exported
/// by Riverpod, so these three declarations rely on inference rather than the
/// explicit annotations used elsewhere in this file.
final libraryListingProvider =
    StreamProvider.family<List<LibraryFile>, LibraryQuery>(
      (Ref ref, LibraryQuery query) =>
          ref.watch(libraryRepositoryProvider).watch(query),
      name: 'libraryListing',
    );

/// Recent documents for the home screen.
final StreamProvider<List<LibraryFile>> recentFilesProvider =
    StreamProvider<List<LibraryFile>>(
      (Ref ref) => ref
          .watch(libraryRepositoryProvider)
          .watch(const LibraryQuery(filter: LibraryFilter.recent, limit: 10)),
      name: 'recentFiles',
    );

final StreamProvider<List<LibraryFile>> favouriteFilesProvider =
    StreamProvider<List<LibraryFile>>(
      (Ref ref) => ref
          .watch(libraryRepositoryProvider)
          .watch(const LibraryQuery(filter: LibraryFilter.favourites)),
      name: 'favouriteFiles',
    );

/// A single document, for the viewer.
final libraryFileProvider = FutureProvider.family<LibraryFile?, int>(
  (Ref ref, int id) async =>
      (await ref.watch(libraryRepositoryProvider).byId(id)).valueOrNull,
  name: 'libraryFile',
);

final FutureProvider<List<String>> libraryTagsProvider =
    FutureProvider<List<String>>(
      (Ref ref) async => (await ref.watch(libraryRepositoryProvider).allTags())
          .getOrElse(const <String>[]),
      name: 'libraryTags',
    );

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

/// Outcome of an import, so the UI can report partial success honestly rather
/// than claiming everything worked.
@immutable
class ImportOutcome {
  const ImportOutcome({
    required this.imported,
    this.failedCount = 0,
    this.failure,
  });

  const ImportOutcome.cancelled()
    : imported = const <LibraryFile>[],
      failedCount = 0,
      failure = null;

  final List<LibraryFile> imported;
  final int failedCount;
  final Failure? failure;

  bool get isCancelled =>
      imported.isEmpty && failedCount == 0 && failure == null;

  bool get hasPartialFailure => imported.isNotEmpty && failedCount > 0;

  String get summary {
    if (failure != null) return failure!.message;
    if (isCancelled) return '';
    if (imported.isEmpty) return 'Nothing could be imported.';
    final String noun = imported.length == 1 ? 'document' : 'documents';
    if (failedCount == 0) return 'Added ${imported.length} $noun';
    return 'Added ${imported.length} $noun, $failedCount could not be read';
  }
}

/// Import, delete, favourite and rename.
///
/// Exposed as an `AsyncNotifier<void>` so the UI can show a busy state during a
/// large import without every screen inventing its own loading flag.
class LibraryActions extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  LibraryRepository get _repository => ref.read(libraryRepositoryProvider);

  /// Opens the picker and imports whatever comes back.
  Future<ImportOutcome> importFromPicker({
    PickerScope scope = PickerScope.pdf,
    bool allowMultiple = true,
  }) async {
    state = const AsyncValue<void>.loading();

    final FileImportService importer = ref.read(fileImportServiceProvider);
    final Result<List<File>> picked = await importer.pick(
      scope: scope,
      allowMultiple: allowMultiple,
    );

    final Failure? pickFailure = picked.failureOrNull;
    if (pickFailure != null) {
      state = AsyncValue<void>.error(pickFailure, StackTrace.current);
      return ImportOutcome(
        imported: const <LibraryFile>[],
        failure: pickFailure,
      );
    }

    final List<File> files = picked.valueOrNull ?? const <File>[];
    if (files.isEmpty) {
      state = const AsyncValue<void>.data(null);
      return const ImportOutcome.cancelled();
    }

    int failed = 0;
    final Result<List<LibraryFile>> result = await _repository.importAll(
      files,
      onFailure: (File _, Object _) => failed++,
    );

    state = const AsyncValue<void>.data(null);
    ref.invalidate(libraryTagsProvider);

    return result.fold(
      onSuccess: (List<LibraryFile> imported) =>
          ImportOutcome(imported: imported, failedCount: failed),
      onFailure: (Failure failure) =>
          ImportOutcome(imported: const <LibraryFile>[], failure: failure),
    );
  }

  /// Imports files the app already has on disk — a scan, or a tool's output.
  Future<ImportOutcome> importFiles(
    List<File> files, {
    FileOriginHint origin = FileOriginHint.generated,
    String? producedByToolId,
  }) async {
    if (files.isEmpty) return const ImportOutcome.cancelled();

    state = const AsyncValue<void>.loading();
    int failed = 0;

    final Result<List<LibraryFile>> result = await _repository.importAll(
      files,
      origin: origin,
      producedByToolId: producedByToolId,
      onFailure: (File _, Object _) => failed++,
    );

    state = const AsyncValue<void>.data(null);

    return result.fold(
      onSuccess: (List<LibraryFile> imported) =>
          ImportOutcome(imported: imported, failedCount: failed),
      onFailure: (Failure failure) =>
          ImportOutcome(imported: const <LibraryFile>[], failure: failure),
    );
  }

  Future<Result<LibraryFile>> toggleFavourite(LibraryFile file) =>
      _repository.setFavourite(file.id, favourite: !file.isFavourite);

  Future<Result<LibraryFile>> rename(LibraryFile file, String newName) =>
      _repository.rename(file.id, newName);

  Future<Result<LibraryFile>> setTags(
    LibraryFile file,
    List<String> tags,
  ) async {
    final Result<LibraryFile> result = await _repository.setTags(file.id, tags);
    ref.invalidate(libraryTagsProvider);
    return result;
  }

  Future<Result<void>> delete(
    LibraryFile file, {
    bool deleteFromDisk = false,
  }) => _repository.remove(file.id, deleteFromDisk: deleteFromDisk);

  Future<Result<void>> deleteAll(
    List<LibraryFile> files, {
    bool deleteFromDisk = false,
  }) => _repository.removeAll(
    files.map((LibraryFile f) => f.id).toList(),
    deleteFromDisk: deleteFromDisk,
  );

  Future<Result<void>> markOpened(LibraryFile file) =>
      _repository.markOpened(file.id);

  Future<Result<void>> saveReadPosition(int id, int pageIndex) =>
      _repository.saveReadPosition(id, pageIndex);

  /// Flags records whose file has disappeared. Called on app resume.
  Future<void> reconcile() async {
    await _repository.reconcileWithDisk();
  }
}

final AsyncNotifierProvider<LibraryActions, void> libraryActionsProvider =
    AsyncNotifierProvider<LibraryActions, void>(
      LibraryActions.new,
      name: 'libraryActions',
    );

/// Bytes held by documents inside app storage.
final FutureProvider<int> libraryStorageUsedProvider = FutureProvider<int>(
  (Ref ref) async =>
      (await ref.watch(libraryRepositoryProvider).storageUsed()).getOrElse(0),
  name: 'libraryStorageUsed',
);
