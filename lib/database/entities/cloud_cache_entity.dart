import 'package:isar_community/isar.dart';

part 'cloud_cache_entity.g.dart';

/// Remote storage backends the app can browse.
enum CloudProvider { googleDrive, dropbox, oneDrive, iCloud, box, webDav }

/// Sync state of a cached remote entry.
enum CloudSyncState {
  remoteOnly,
  downloading,
  cached,
  uploading,
  conflict,
  error,
}

/// A remote file or folder the app has seen.
///
/// This is a *cache*, not a source of truth: it exists so the cloud browser can
/// render instantly and work offline, and every row is re-validated against the
/// provider on the next successful list.
@collection
class CloudCacheEntity {
  Id id = Isar.autoIncrement;

  @enumerated
  late CloudProvider provider;

  /// Provider-assigned identifier. Unique per provider — the composite index
  /// below is what makes a lookup by (provider, remoteId) a single seek.
  late String remoteId;

  @Index(
    composite: <CompositeIndex>[CompositeIndex('remoteId')],
    unique: true,
    replace: true,
  )
  late int providerIndex;

  late String name;

  /// Remote parent id, or null at the provider's root.
  @Index()
  String? parentRemoteId;

  bool isFolder = false;

  int sizeBytes = 0;

  String? mimeType;

  /// Provider revision/etag, used to detect a remote change without a download.
  String? revision;

  DateTime? remoteModifiedAt;

  @enumerated
  CloudSyncState syncState = CloudSyncState.remoteOnly;

  /// Local path once downloaded.
  String? localPath;

  /// `LibraryFileEntity.id` after import, linking the two views of one file.
  int? libraryFileId;

  @Index()
  late DateTime cachedAt;

  DateTime? lastSyncedAt;

  /// Message from the last failed sync attempt, shown in the row's error state.
  String? lastError;
}
