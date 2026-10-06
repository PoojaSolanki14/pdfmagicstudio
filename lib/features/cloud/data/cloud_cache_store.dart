import 'dart:io';

import 'package:isar_community/isar.dart';

import '../../../core/logging/app_logger.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import '../../../database/isar_service.dart';
import '../domain/cloud_entry.dart';

/// The local mirror of what the app has seen on a remote provider.
///
/// **A cache, and never the answer.** Nothing here is authoritative: every row
/// is replaced by the next successful listing of the folder it belongs to. What
/// it buys is the two seconds between opening the browser and the network
/// answering — the folder the user was in last time paints immediately, marked
/// as cached, instead of a spinner over an empty list. On a train with no
/// signal, it is also the difference between "here is what was in this folder,
/// and here is which of them you already have" and a blank error.
///
/// **One deliberate departure from the provider's own data.** A row's
/// [CloudCacheEntity.parentRemoteId] is set to the folder id the app *asked
/// for*, not to the parent the provider reported. For Drive those differ at the
/// root: listing with no folder id queries `'root' in parents`, and every file
/// that comes back names the account's real root folder id as its parent. Keying
/// the cache on what the provider said would mean the rows written for the root
/// could never be found again, because nothing ever asks for that id.
///
/// **What survives a refresh.** [localPath] and [libraryFileId] are the two
/// facts the provider cannot tell us — that this app has already downloaded and
/// catalogued the file — so a re-list carries them across rather than resetting
/// every row to `remoteOnly`. Losing them would make the browser offer to import
/// a document the user already has, every time the folder is opened.
class CloudCacheStore {
  CloudCacheStore(this._isarService);

  final IsarService _isarService;

  Isar get _isar => _isarService.isar;

  IsarCollection<CloudCacheEntity> get _entries => _isar.cloudCacheEntitys;

  /// Rows previously seen in [folderId], or at the provider's root when it is
  /// null. Returns null when the folder has never been listed — which the
  /// browser shows as a loading state rather than as an empty folder.
  Future<CloudListing?> listing(
    CloudProvider provider, {
    String? folderId,
  }) async {
    try {
      final List<CloudCacheEntity> rows = await _rowsIn(
        provider,
        folderId: folderId,
      );
      if (rows.isEmpty) return null;

      return CloudListing(
        entries: CloudListing.sorted(rows.map(CloudEntry.fromEntity)),
        folderId: folderId,
        isFromCache: true,
      );
    } catch (error, stackTrace) {
      // A cache read failing is a slower browser, not a broken one.
      AppLogger.warn(
        'Cloud cache read failed',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Replaces everything cached for [folderId] with [entries].
  ///
  /// Called only for a *complete* listing — the first page plus every page the
  /// user paged through. A partial write would leave the cache claiming a
  /// hundred-file folder holds twenty.
  Future<void> saveListing(
    CloudProvider provider,
    List<CloudEntry> entries, {
    String? folderId,
  }) async {
    try {
      final List<CloudCacheEntity> existing = await _rowsIn(
        provider,
        folderId: folderId,
      );
      final Map<String, CloudCacheEntity> byRemoteId =
          <String, CloudCacheEntity>{
            for (final CloudCacheEntity row in existing) row.remoteId: row,
          };

      final Set<String> incoming = entries
          .map((CloudEntry e) => e.remoteId)
          .toSet();

      // Rows for files that are no longer in the folder — moved, renamed into
      // another parent, or deleted. Dropped, because leaving them would show a
      // file that is demonstrably not there any more.
      final List<int> stale = <int>[
        for (final CloudCacheEntity row in existing)
          if (!incoming.contains(row.remoteId)) row.id,
      ];

      final DateTime now = DateTime.now();

      await _isarService.write((Isar isar) async {
        if (stale.isNotEmpty) {
          await isar.cloudCacheEntitys.deleteAll(stale);
        }
        for (final CloudEntry entry in entries) {
          await isar.cloudCacheEntitys.putByProviderIndexRemoteId(
            _merge(byRemoteId[entry.remoteId], entry, folderId, now),
          );
        }
      });
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Cloud cache write failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Records that [entry] has been downloaded and catalogued.
  Future<void> markImported(
    CloudEntry entry, {
    required File file,
    required int libraryFileId,
  }) async {
    try {
      await _isarService.write((Isar isar) async {
        final CloudCacheEntity? existing = await isar.cloudCacheEntitys
            .getByProviderIndexRemoteId(entry.provider.index, entry.remoteId);

        // Parenthesised for the same reason `IsarLibraryRepository` does it:
        // `..` binds looser than `??`, so the cascade would apply to the whole
        // expression anyway — correct, but only to a reader who has the
        // precedence table memorised.
        final CloudCacheEntity row =
            (existing ??
                  _merge(null, entry, entry.parentRemoteId, DateTime.now()))
              ..syncState = CloudSyncState.cached
              ..localPath = file.path
              ..libraryFileId = libraryFileId
              ..lastSyncedAt = DateTime.now()
              ..lastError = null;

        await isar.cloudCacheEntitys.putByProviderIndexRemoteId(row);
      });
    } catch (error, stackTrace) {
      // The file is downloaded and in the library; only the browser's "already
      // imported" badge is lost, and the next listing rebuilds the row.
      AppLogger.warn(
        'Could not record the cloud import of ${entry.name}',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Forgets everything cached for [provider]. Run on disconnect, because rows
  /// describing another account's files are worse than no rows at all.
  Future<void> clear(CloudProvider provider) async {
    try {
      await _isarService.write((Isar isar) async {
        await isar.cloudCacheEntitys
            .filter()
            .providerEqualTo(provider)
            .deleteAll();
      });
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not clear the cloud cache',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<List<CloudCacheEntity>> _rowsIn(
    CloudProvider provider, {
    String? folderId,
  }) {
    if (folderId == null) {
      return _entries
          .filter()
          .providerEqualTo(provider)
          .parentRemoteIdIsNull()
          .findAll();
    }
    return _entries
        .filter()
        .providerEqualTo(provider)
        .parentRemoteIdEqualTo(folderId)
        .findAll();
  }

  /// Folds a fresh listing row onto whatever the cache already held for it.
  static CloudCacheEntity _merge(
    CloudCacheEntity? existing,
    CloudEntry entry,
    String? folderId,
    DateTime now,
  ) {
    // A row whose bytes are on disk under a path that has since been deleted is
    // not cached — the browser would offer to open a file that is not there.
    final String? localPath = existing?.localPath;
    final bool stillOnDisk =
        localPath != null &&
        localPath.isNotEmpty &&
        File(localPath).existsSync();

    // A changed revision means the remote file is not the one that was
    // downloaded, so the local copy stops counting as this entry's content.
    final bool revisionMatches =
        existing == null ||
        existing.revision == null ||
        entry.revision == null ||
        existing.revision == entry.revision;

    final bool keepLocal = stillOnDisk && revisionMatches;

    return (existing ?? CloudCacheEntity())
      ..provider = entry.provider
      ..providerIndex = entry.provider.index
      ..remoteId = entry.remoteId
      ..name = entry.name
      ..isFolder = entry.isFolder
      ..parentRemoteId = folderId
      ..sizeBytes = entry.sizeBytes
      ..mimeType = entry.mimeType
      ..revision = entry.revision
      ..remoteModifiedAt = entry.remoteModifiedAt
      ..syncState = keepLocal
          ? CloudSyncState.cached
          : CloudSyncState.remoteOnly
      ..localPath = keepLocal ? localPath : null
      ..libraryFileId = keepLocal ? existing?.libraryFileId : null
      ..cachedAt = now;
  }
}
