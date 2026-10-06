import 'dart:async';
import 'dart:io';

import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as p;

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../database/entities/library_file_entity.dart';
import '../../../database/isar_service.dart';
import '../domain/library_file.dart';
import '../domain/library_repository.dart';
import 'pdf_inspector.dart';
import 'thumbnail_service.dart';

/// Isar-backed implementation of [LibraryRepository].
///
/// Sorting and filtering are done in Dart rather than in Isar's query builder.
/// That is a deliberate trade: the library is bounded by
/// `AppConstants.maxRecentFiles` and a few hundred documents at most, sorting
/// that many objects costs microseconds, and it keeps the six sort orders and
/// the multi-field search readable as ordinary code instead of six generated
/// query chains that have to be kept in sync.
class IsarLibraryRepository implements LibraryRepository {
  // Dart forbids named parameters beginning with an underscore, so the
  // initializing formal this lint asks for (`this._isarService`) cannot be
  // written for a named constructor. The suppression is the accurate response.
  // ignore_for_file: prefer_initializing_formals
  IsarLibraryRepository({
    required IsarService isarService,
    required FileSystemService fileSystem,
    required ThumbnailService thumbnails,
  }) : _isarService = isarService,
       _fileSystem = fileSystem,
       _thumbnails = thumbnails;

  final IsarService _isarService;
  final FileSystemService _fileSystem;
  final ThumbnailService _thumbnails;

  Isar get _isar => _isarService.isar;

  IsarCollection<LibraryFileEntity> get _files => _isar.libraryFileEntitys;

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  @override
  Stream<List<LibraryFile>> watch(LibraryQuery query) async* {
    yield await _query(query);
    // `fireImmediately: false` — the initial value is yielded above, and Isar
    // would otherwise emit a duplicate first frame.
    await for (final void _ in _files.watchLazy()) {
      yield await _query(query);
    }
  }

  @override
  Future<Result<List<LibraryFile>>> list(LibraryQuery query) =>
      guardAsync<List<LibraryFile>>(() => _query(query));

  @override
  Future<Result<LibraryFile?>> byId(int id) =>
      guardAsync<LibraryFile?>(() async {
        final LibraryFileEntity? entity = await _files.get(id);
        return entity == null ? null : LibraryFile.fromEntity(entity);
      });

  @override
  Future<Result<LibraryFile?>> byPath(String path) =>
      guardAsync<LibraryFile?>(() async {
        final LibraryFileEntity? entity = await _files
            .filter()
            .pathEqualTo(path)
            .findFirst();
        return entity == null ? null : LibraryFile.fromEntity(entity);
      });

  Future<List<LibraryFile>> _query(LibraryQuery query) async {
    final List<LibraryFileEntity> all = await _files.where().findAll();

    Iterable<LibraryFileEntity> results = all;

    if (!query.includeMissing) {
      results = results.where((LibraryFileEntity e) => !e.isMissing);
    }

    results = switch (query.filter) {
      LibraryFilter.all => results,
      LibraryFilter.recent => results.where(
        (LibraryFileEntity e) => e.openCount > 0,
      ),
      LibraryFilter.favourites => results.where(
        (LibraryFileEntity e) => e.isFavourite,
      ),
      LibraryFilter.scanned => results.where(
        (LibraryFileEntity e) => e.origin == FileOrigin.scanned,
      ),
      LibraryFilter.created => results.where(
        (LibraryFileEntity e) => e.origin == FileOrigin.generated,
      ),
    };

    final String? tag = query.tag?.toLowerCase();
    if (tag != null) {
      results = results.where((LibraryFileEntity e) => e.tags.contains(tag));
    }

    final String term = (query.searchTerm ?? '').trim().toLowerCase();
    if (term.isNotEmpty) {
      results = results.where((LibraryFileEntity e) => _matches(e, term));
    }

    final List<LibraryFile> mapped = results
        .map(LibraryFile.fromEntity)
        .toList(growable: false);

    final List<LibraryFile> sorted = _sort(mapped, query.sort);

    final int? limit = query.limit;
    if (limit != null && sorted.length > limit) {
      return sorted.sublist(0, limit);
    }
    return sorted;
  }

  /// Matches a search term against the file name, the embedded title, the
  /// author and the tags — in that order of likelihood.
  ///
  /// `contentKeywords` is consulted last and is, as of Phase 12, always empty:
  /// nothing writes to it. The OCR feature stores its text in its own
  /// collection, and connecting the two means either the OCR repository writing
  /// into the library's collection or this synchronous filter awaiting an
  /// async lookup — neither of which is a change to make in a release phase.
  /// So searching does not look inside a scan yet, and the README says so
  /// rather than this comment implying otherwise.
  bool _matches(LibraryFileEntity entity, String term) {
    if (entity.fileName.toLowerCase().contains(term)) return true;
    if ((entity.metadata?.title ?? '').toLowerCase().contains(term)) {
      return true;
    }
    if ((entity.metadata?.author ?? '').toLowerCase().contains(term)) {
      return true;
    }
    if (entity.tags.any((String t) => t.contains(term))) {
      return true;
    }
    return entity.contentKeywords.any((String k) => k.contains(term));
  }

  List<LibraryFile> _sort(List<LibraryFile> files, LibrarySort sort) {
    final List<LibraryFile> sorted = List<LibraryFile>.of(files);
    switch (sort) {
      case LibrarySort.recent:
        sorted.sort(
          (LibraryFile a, LibraryFile b) =>
              b.lastActivityAt.compareTo(a.lastActivityAt),
        );
      case LibrarySort.nameAscending:
        sorted.sort(
          (LibraryFile a, LibraryFile b) =>
              a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()),
        );
      case LibrarySort.nameDescending:
        sorted.sort(
          (LibraryFile a, LibraryFile b) =>
              b.fileName.toLowerCase().compareTo(a.fileName.toLowerCase()),
        );
      case LibrarySort.newestFirst:
        sorted.sort(
          (LibraryFile a, LibraryFile b) => b.addedAt.compareTo(a.addedAt),
        );
      case LibrarySort.largestFirst:
        sorted.sort(
          (LibraryFile a, LibraryFile b) => b.sizeBytes.compareTo(a.sizeBytes),
        );
      case LibrarySort.mostUsed:
        sorted.sort((LibraryFile a, LibraryFile b) {
          final int byCount = b.openCount.compareTo(a.openCount);
          // Ties broken by recency, so a list of never-opened files still has a
          // stable, sensible order rather than an arbitrary one.
          return byCount != 0
              ? byCount
              : b.lastActivityAt.compareTo(a.lastActivityAt);
        });
    }
    return sorted;
  }

  // ---------------------------------------------------------------------------
  // Import
  // ---------------------------------------------------------------------------

  @override
  Future<Result<LibraryFile>> import(
    File file, {
    FileOriginHint origin = FileOriginHint.imported,
    String? producedByToolId,
  }) => guardAsync<LibraryFile>(
    () => _import(file, origin: origin, producedByToolId: producedByToolId),
  );

  Future<LibraryFile> _import(
    File file, {
    required FileOriginHint origin,
    String? producedByToolId,
  }) async {
    if (!file.existsSync()) {
      throw const StorageFailure(message: 'That file no longer exists.');
    }

    final int size = await file.length();
    final String hash = await _fileSystem.quickHash(file);
    final String name = p.basename(file.path);
    final String extension = p
        .extension(file.path)
        .replaceFirst('.', '')
        .toLowerCase();
    final DateTime now = DateTime.now();

    // A file already known by path is refreshed rather than duplicated.
    final LibraryFileEntity? existing = await _files
        .filter()
        .pathEqualTo(file.path)
        .findFirst();

    // Parenthesised deliberately: `..` binds looser than `??`, so without them
    // the cascade would still apply to the whole expression — correct, but only
    // to a reader who has the precedence table memorised.
    final LibraryFileEntity entity = (existing ?? LibraryFileEntity())
      ..path = file.path
      ..fileName = name
      ..extension = extension
      ..sizeBytes = size
      ..modifiedAt = file.statSync().modified
      ..isMissing = false;

    if (existing == null) {
      entity
        ..addedAt = now
        ..lastOpenedAt = now
        ..origin = switch (origin) {
          FileOriginHint.imported => FileOrigin.imported,
          FileOriginHint.scanned => FileOrigin.scanned,
          FileOriginHint.generated => FileOrigin.generated,
          FileOriginHint.cloud => FileOrigin.cloud,
        }
        ..producedByToolId = producedByToolId;
    }

    // A changed hash means the bytes changed: the cached thumbnail and the
    // recorded page count no longer describe this file.
    final bool contentChanged =
        entity.quickHash != null && entity.quickHash != hash;
    if (contentChanged) {
      await _thumbnails.invalidate(entity.quickHash!);
      entity.thumbnailPath = null;
    }
    entity.quickHash = hash;

    if (extension == 'pdf' && (existing == null || contentChanged)) {
      final PdfInspection? inspection = await PdfInspector.tryInspect(file);
      if (inspection != null) {
        entity
          ..pageCount = inspection.pageCount
          ..isEncrypted = inspection.isEncrypted || inspection.needsPassword
          ..metadata = _toEmbed(inspection);
      }
    }

    final int id = await _isarService.write<int>(
      (Isar isar) => isar.libraryFileEntitys.put(entity),
    );

    // Thumbnails are rendered after the record exists, so the file appears in
    // the list immediately and fills in its image a moment later.
    unawaited(_attachThumbnail(id, file, hash));

    final LibraryFileEntity? saved = await _files.get(id);
    return LibraryFile.fromEntity(saved!);
  }

  PdfMetadataEmbed? _toEmbed(PdfInspection inspection) {
    final PdfMetadata? source = inspection.metadata;
    if (source == null) return null;
    return PdfMetadataEmbed(
      title: source.title,
      author: source.author,
      subject: source.subject,
      keywords: source.keywords,
      producer: source.producer,
      creator: source.creator,
      createdAt: source.createdAt,
      modifiedAt: source.modifiedAt,
    );
  }

  Future<void> _attachThumbnail(int id, File file, String hash) async {
    if (p.extension(file.path).toLowerCase() != '.pdf') return;

    final File? thumbnail = await _thumbnails.generate(file, sourceHash: hash);
    if (thumbnail == null) return;

    try {
      await _isarService.write<void>((Isar isar) async {
        final LibraryFileEntity? entity = await isar.libraryFileEntitys.get(id);
        if (entity == null) return;
        entity.thumbnailPath = thumbnail.path;
        await isar.libraryFileEntitys.put(entity);
      });
    } catch (error, stackTrace) {
      AppLogger.debug('Could not store thumbnail path', data: error);
      AppLogger.trace('$stackTrace');
    }
  }

  @override
  Future<Result<List<LibraryFile>>> importAll(
    List<File> files, {
    FileOriginHint origin = FileOriginHint.imported,
    String? producedByToolId,
    void Function(File file, Object error)? onFailure,
  }) => guardAsync<List<LibraryFile>>(() async {
    final List<LibraryFile> imported = <LibraryFile>[];
    for (final File file in files) {
      try {
        imported.add(
          await _import(
            file,
            origin: origin,
            producedByToolId: producedByToolId,
          ),
        );
      } catch (error, stackTrace) {
        // One bad file must not discard the rest of the batch.
        AppLogger.warn(
          'Import failed for ${file.path}',
          error: error,
          stackTrace: stackTrace,
        );
        onFailure?.call(file, error);
      }
    }
    return imported;
  });

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  @override
  Future<Result<void>> markOpened(int id) => guardAsync<void>(() async {
    await _isarService.write<void>((Isar isar) async {
      final LibraryFileEntity? entity = await isar.libraryFileEntitys.get(id);
      if (entity == null) return;
      entity
        ..lastOpenedAt = DateTime.now()
        ..openCount = entity.openCount + 1;
      await isar.libraryFileEntitys.put(entity);
    });
  });

  @override
  Future<Result<void>> saveReadPosition(int id, int pageIndex) =>
      guardAsync<void>(() async {
        await _isarService.write<void>((Isar isar) async {
          final LibraryFileEntity? entity = await isar.libraryFileEntitys.get(
            id,
          );
          if (entity == null || entity.lastReadPage == pageIndex) return;
          entity.lastReadPage = pageIndex;
          await isar.libraryFileEntitys.put(entity);
        });
      });

  @override
  Future<Result<LibraryFile>> setFavourite(int id, {required bool favourite}) =>
      _update(id, (LibraryFileEntity entity) {
        entity.isFavourite = favourite;
      });

  @override
  Future<Result<LibraryFile>> setTags(int id, List<String> tags) => _update(
    id,
    (LibraryFileEntity entity) => entity.tags = tags
        .map((String t) => t.trim().toLowerCase())
        .where((String t) => t.isNotEmpty)
        .toSet()
        .toList(),
  );

  /// Renames the file on disk *and* the record, keeping the two in step.
  ///
  /// The rename happens first: if it fails there is nothing to roll back, but
  /// updating the record first would leave a row pointing at a path that does
  /// not exist.
  @override
  Future<Result<LibraryFile>> rename(int id, String newName) =>
      guardAsync<LibraryFile>(() async {
        final LibraryFileEntity? entity = await _files.get(id);
        if (entity == null) {
          throw const StorageFailure(
            message: 'That document is no longer in your library.',
          );
        }

        final String extension = p.extension(entity.path);
        final String safeStem = FileSystemService.sanitiseFileName(
          p.basenameWithoutExtension(newName),
        );
        if (safeStem.isEmpty) {
          throw const ValidationFailure(message: 'Enter a file name.');
        }

        final File source = File(entity.path);
        final File target = _fileSystem.uniqueFileIn(
          source.parent,
          safeStem,
          extension: extension,
        );

        if (source.existsSync()) {
          await source.rename(target.path);
        }

        await _isarService.write<void>((Isar isar) async {
          final LibraryFileEntity? row = await isar.libraryFileEntitys.get(id);
          if (row == null) return;
          row
            ..path = target.path
            ..fileName = p.basename(target.path);
          await isar.libraryFileEntitys.put(row);
        });

        final LibraryFileEntity? updated = await _files.get(id);
        return LibraryFile.fromEntity(updated!);
      });

  Future<Result<LibraryFile>> _update(
    int id,
    void Function(LibraryFileEntity entity) mutate,
  ) => guardAsync<LibraryFile>(() async {
    await _isarService.write<void>((Isar isar) async {
      final LibraryFileEntity? entity = await isar.libraryFileEntitys.get(id);
      if (entity == null) return;
      mutate(entity);
      await isar.libraryFileEntitys.put(entity);
    });

    final LibraryFileEntity? updated = await _files.get(id);
    if (updated == null) {
      throw const StorageFailure(
        message: 'That document is no longer in your library.',
      );
    }
    return LibraryFile.fromEntity(updated);
  });

  @override
  Future<Result<List<String>>> allTags() => guardAsync<List<String>>(() async {
    final List<LibraryFileEntity> all = await _files.where().findAll();
    final Set<String> tags = <String>{
      for (final LibraryFileEntity entity in all) ...entity.tags,
    };
    return tags.toList()..sort();
  });

  // ---------------------------------------------------------------------------
  // Removal
  // ---------------------------------------------------------------------------

  @override
  Future<Result<void>> remove(int id, {bool deleteFromDisk = false}) =>
      removeAll(<int>[id], deleteFromDisk: deleteFromDisk);

  @override
  Future<Result<void>> removeAll(
    List<int> ids, {
    bool deleteFromDisk = false,
  }) => guardAsync<void>(() async {
    final List<LibraryFileEntity> entities = <LibraryFileEntity>[
      for (final int id in ids)
        if (await _files.get(id) case final LibraryFileEntity entity) entity,
    ];

    await _isarService.write<void>(
      (Isar isar) => isar.libraryFileEntitys.deleteAll(ids),
    );

    for (final LibraryFileEntity entity in entities) {
      if (entity.quickHash != null) {
        await _thumbnails.invalidate(entity.quickHash!);
      }

      if (!deleteFromDisk) continue;

      // Only ever unlink files inside the app's own directory. A document the
      // user imported from their own storage belongs to them, and deleting it
      // because they tidied a list would be data loss.
      if (!_isInsideAppStorage(entity.path)) {
        AppLogger.info(
          'Skipping disk delete for external file: ${entity.path}',
        );
        continue;
      }
      await _fileSystem.deleteQuietly(File(entity.path));
    }
  });

  bool _isInsideAppStorage(String path) =>
      p.isWithin(_fileSystem.rootDir.path, path) ||
      p.isWithin(_fileSystem.tempDir.path, path);

  // ---------------------------------------------------------------------------
  // Maintenance
  // ---------------------------------------------------------------------------

  @override
  Future<Result<int>> reconcileWithDisk() => guardAsync<int>(() async {
    final List<LibraryFileEntity> all = await _files.where().findAll();
    final List<LibraryFileEntity> changed = <LibraryFileEntity>[];

    for (final LibraryFileEntity entity in all) {
      final bool missing = !File(entity.path).existsSync();
      if (missing != entity.isMissing) {
        entity.isMissing = missing;
        changed.add(entity);
      }
    }

    if (changed.isNotEmpty) {
      await _isarService.write<void>(
        (Isar isar) => isar.libraryFileEntitys.putAll(changed),
      );
      AppLogger.info('Reconciled ${changed.length} library records with disk');
    }
    return changed.length;
  });

  @override
  Future<Result<int>> purgeMissing() => guardAsync<int>(() async {
    final List<LibraryFileEntity> missing = await _files
        .filter()
        .isMissingEqualTo(true)
        .findAll();

    if (missing.isEmpty) return 0;

    await _isarService.write<void>(
      (Isar isar) => isar.libraryFileEntitys.deleteAll(
        missing.map((LibraryFileEntity e) => e.id).toList(),
      ),
    );
    return missing.length;
  });

  @override
  Future<Result<int>> storageUsed() => guardAsync<int>(() async {
    final List<LibraryFileEntity> all = await _files.where().findAll();
    int total = 0;
    for (final LibraryFileEntity entity in all) {
      if (_isInsideAppStorage(entity.path)) total += entity.sizeBytes;
    }
    return total;
  });
}
