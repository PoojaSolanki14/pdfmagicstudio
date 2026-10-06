import 'dart:io';

import '../../../core/error/result.dart';
import 'library_file.dart';

/// Query parameters for a library listing.
class LibraryQuery {
  const LibraryQuery({
    this.filter = LibraryFilter.all,
    this.sort = LibrarySort.recent,
    this.searchTerm,
    this.tag,
    this.limit,
    this.includeMissing = false,
  });

  final LibraryFilter filter;
  final LibrarySort sort;

  /// Matched against the file name, the PDF title and any OCR'd content.
  final String? searchTerm;

  final String? tag;
  final int? limit;

  /// Whether rows whose file has vanished are included. The library shows them
  /// greyed out so the user can remove them deliberately; pickers do not.
  final bool includeMissing;

  LibraryQuery copyWith({
    LibraryFilter? filter,
    LibrarySort? sort,
    String? searchTerm,
    bool clearSearch = false,
    String? tag,
    bool clearTag = false,
    int? limit,
    bool? includeMissing,
  }) => LibraryQuery(
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    searchTerm: clearSearch ? null : (searchTerm ?? this.searchTerm),
    tag: clearTag ? null : (tag ?? this.tag),
    limit: limit ?? this.limit,
    includeMissing: includeMissing ?? this.includeMissing,
  );
}

/// Persistence and lifecycle for the document library.
///
/// The repository owns the *record*, not the bytes: deleting a row does not
/// necessarily delete the file, because a document the user imported from
/// their own storage is theirs, not the app's. Only files the app produced or
/// copied into its own directory are removed from disk, and only when asked.
abstract interface class LibraryRepository {
  /// Live list for [query]. Re-emits whenever anything matching it changes,
  /// which is what lets the Files tab update after an import without polling.
  Stream<List<LibraryFile>> watch(LibraryQuery query);

  Future<Result<List<LibraryFile>>> list(LibraryQuery query);

  Future<Result<LibraryFile?>> byId(int id);

  Future<Result<LibraryFile?>> byPath(String path);

  /// Adds [file] to the library, or returns the existing record when the same
  /// path is already known. Reads page count, encryption state and metadata,
  /// and schedules a thumbnail.
  Future<Result<LibraryFile>> import(
    File file, {
    FileOriginHint origin = FileOriginHint.imported,
    String? producedByToolId,
  });

  /// Bulk import. Returns the records that succeeded; failures are reported
  /// through [onFailure] rather than aborting the batch, because one corrupt
  /// file should not discard nine good ones.
  Future<Result<List<LibraryFile>>> importAll(
    List<File> files, {
    FileOriginHint origin = FileOriginHint.imported,
    String? producedByToolId,
    void Function(File file, Object error)? onFailure,
  });

  /// Records that the user opened the document: bumps the counter and the
  /// timestamp so "recent" and "most used" stay accurate.
  Future<Result<void>> markOpened(int id);

  /// Stores the reading position so the viewer can restore it.
  Future<Result<void>> saveReadPosition(int id, int pageIndex);

  Future<Result<LibraryFile>> setFavourite(int id, {required bool favourite});

  Future<Result<LibraryFile>> rename(int id, String newName);

  Future<Result<LibraryFile>> setTags(int id, List<String> tags);

  /// Every tag in use, for the filter chips.
  Future<Result<List<String>>> allTags();

  /// Removes the record. [deleteFromDisk] additionally unlinks the file — only
  /// safe for documents inside the app's own directory.
  Future<Result<void>> remove(int id, {bool deleteFromDisk = false});

  Future<Result<void>> removeAll(List<int> ids, {bool deleteFromDisk = false});

  /// Re-checks every record against the filesystem and flags the ones whose
  /// file has gone. Cheap enough to run on app resume.
  Future<Result<int>> reconcileWithDisk();

  /// Drops records whose file is missing.
  Future<Result<int>> purgeMissing();

  /// Total bytes occupied by library files that live inside app storage.
  Future<Result<int>> storageUsed();
}

/// Where a document came from, as told to [LibraryRepository.import].
///
/// Distinct from the persisted `FileOrigin` so callers do not have to import a
/// database enum to add a file.
enum FileOriginHint { imported, scanned, generated, cloud }
