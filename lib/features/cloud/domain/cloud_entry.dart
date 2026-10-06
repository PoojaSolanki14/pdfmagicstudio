import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../database/entities/cloud_cache_entity.dart';

/// Everything the UI needs to know about one remote backend.
///
/// A descriptor rather than a `switch` in three screens, for the same reason
/// `PdfToolCatalog` is one: the provider grid, the browser's app bar and the
/// "not in this build" screen all ask the same three questions, and they must
/// not be able to disagree about the answers.
///
/// Carrying an [IconData] puts a Flutter type in the domain layer. That is the
/// same trade the tool catalog makes and for the same reason — `IconData` is a
/// framework value, not a vendor SDK, and the layering rule this project holds
/// to is about not letting `firebase_auth.User` or `PdfDocument` above the
/// repository line.
enum CloudProviderInfo {
  googleDrive(
    provider: CloudProvider.googleDrive,
    label: 'Google Drive',
    icon: Icons.add_to_drive_rounded,
    accent: Color(0xFF1A73E8),
    detail:
        'Browses My Drive read-only. Google Docs, Sheets and Slides are '
        'exported as PDF, because a native Google file has no bytes to '
        'download.',
  ),
  dropbox(
    provider: CloudProvider.dropbox,
    label: 'Dropbox',
    icon: Icons.cloud_rounded,
    accent: Color(0xFF0061FF),
    detail: 'Browses your Dropbox and imports the documents you choose.',
  ),
  oneDrive(
    provider: CloudProvider.oneDrive,
    label: 'OneDrive',
    icon: Icons.cloud_queue_rounded,
    accent: Color(0xFF0078D4),
    detail: 'Browses OneDrive, personal or work, through Microsoft Graph.',
  ),
  iCloud(
    provider: CloudProvider.iCloud,
    label: 'iCloud Drive',
    icon: Icons.cloud_circle_rounded,
    accent: Color(0xFF3693F3),
    detail:
        'Reached through the system document picker on iOS rather than an '
        'API — Apple exposes no third-party browse interface.',
  ),
  box(
    provider: CloudProvider.box,
    label: 'Box',
    icon: Icons.inventory_2_rounded,
    accent: Color(0xFF0061D5),
    detail: 'Browses a Box account and imports the documents you choose.',
  ),
  webDav(
    provider: CloudProvider.webDav,
    label: 'WebDAV',
    icon: Icons.dns_rounded,
    accent: Color(0xFF6B7280),
    detail:
        'Any WebDAV server — Nextcloud, ownCloud, a NAS — given a URL and '
        'credentials.',
  );

  const CloudProviderInfo({
    required this.provider,
    required this.label,
    required this.icon,
    required this.accent,
    required this.detail,
  });

  /// The persisted enum this descriptor describes.
  final CloudProvider provider;

  final String label;
  final IconData icon;
  final Color accent;

  /// One paragraph shown before the user connects: what this backend gives
  /// them, and where it stops.
  final String detail;

  /// Whether this build can actually talk to the backend.
  ///
  /// Drive rides on the Google sign-in this app already ships, so it is live
  /// wherever Firebase credentials are — the OAuth client comes from the same
  /// `google-services.json`. The rest need their own app registration and
  /// redirect URI, which are supplied per build rather than compiled in, and a
  /// build without them says so instead of offering a button that cannot work.
  bool get isConfigured => switch (this) {
    CloudProviderInfo.googleDrive => AppConfig.isGoogleDriveConfigured,
    CloudProviderInfo.dropbox => AppConfig.dropboxClientId.isNotEmpty,
    CloudProviderInfo.oneDrive => AppConfig.oneDriveClientId.isNotEmpty,
    CloudProviderInfo.box => AppConfig.boxClientId.isNotEmpty,
    CloudProviderInfo.webDav => AppConfig.webDavBaseUrl.isNotEmpty,
    // Not a gap that credentials would close: iOS surfaces iCloud Drive through
    // the system document picker, which the app's ordinary file picker already
    // opens. There is no browse API to implement.
    CloudProviderInfo.iCloud => false,
  };

  /// The `--dart-define` that would light this provider up, or null where no
  /// amount of configuration would.
  String? get configurationKey => switch (this) {
    CloudProviderInfo.googleDrive => 'a configured Firebase project',
    CloudProviderInfo.dropbox => 'DROPBOX_CLIENT_ID',
    CloudProviderInfo.oneDrive => 'ONEDRIVE_CLIENT_ID',
    CloudProviderInfo.box => 'BOX_CLIENT_ID',
    CloudProviderInfo.webDav => 'WEBDAV_BASE_URL',
    CloudProviderInfo.iCloud => null,
  };

  static CloudProviderInfo of(CloudProvider provider) => CloudProviderInfo
      .values
      .firstWhere((CloudProviderInfo info) => info.provider == provider);

  /// Providers this build can reach, in display order.
  static List<CloudProviderInfo> get configured => CloudProviderInfo.values
      .where((CloudProviderInfo info) => info.isConfigured)
      .toList(growable: false);
}

/// A connected remote account.
///
/// Deliberately not the provider SDK's own user type — nothing above the
/// repository layer should be able to tell that Drive hands back a
/// `GoogleSignInAccount` and Dropbox would hand back something else.
@immutable
class CloudAccount extends Equatable {
  const CloudAccount({
    required this.provider,
    required this.id,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final CloudProvider provider;

  /// Provider-assigned account identifier.
  final String id;

  final String? displayName;
  final String? email;
  final String? photoUrl;

  /// Best label for the account row: a name, else the address, else the
  /// provider's own name.
  String get label {
    final String name = (displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final String address = (email ?? '').trim();
    if (address.isNotEmpty) return address;
    return CloudProviderInfo.of(provider).label;
  }

  @override
  List<Object?> get props => <Object?>[provider, id, displayName, email];
}

/// One file or folder as it exists on a remote provider.
///
/// The domain counterpart of [CloudCacheEntity]. Immutable and comparable, so a
/// listing can be diffed and a row can be rebuilt without the browser touching
/// Isar — the same arrangement `LibraryFile` has with `LibraryFileEntity`.
@immutable
class CloudEntry extends Equatable {
  const CloudEntry({
    required this.provider,
    required this.remoteId,
    required this.name,
    required this.isFolder,
    this.parentRemoteId,
    this.sizeBytes = 0,
    this.mimeType,
    this.revision,
    this.remoteModifiedAt,
    this.syncState = CloudSyncState.remoteOnly,
    this.localPath,
    this.libraryFileId,
    this.exportsAsPdf = false,
  });

  /// Builds the domain model from a cached row.
  factory CloudEntry.fromEntity(CloudCacheEntity entity) => CloudEntry(
    provider: entity.provider,
    remoteId: entity.remoteId,
    name: entity.name,
    isFolder: entity.isFolder,
    parentRemoteId: entity.parentRemoteId,
    sizeBytes: entity.sizeBytes,
    mimeType: entity.mimeType,
    revision: entity.revision,
    remoteModifiedAt: entity.remoteModifiedAt,
    syncState: entity.syncState,
    localPath: entity.localPath,
    libraryFileId: entity.libraryFileId,
    exportsAsPdf: _isGoogleNative(entity.mimeType),
  );

  final CloudProvider provider;

  /// Provider-assigned identifier, unique within [provider].
  final String remoteId;

  final String name;
  final bool isFolder;

  /// Remote parent, or null at the provider's root.
  final String? parentRemoteId;

  /// Zero for folders, and for files whose provider does not report a size —
  /// which is not the same as an empty file, and is why the UI checks
  /// [hasKnownSize] before printing a figure.
  final int sizeBytes;

  final String? mimeType;

  /// Provider revision or etag. Lets a re-list notice a changed file without
  /// downloading it.
  final String? revision;

  final DateTime? remoteModifiedAt;

  final CloudSyncState syncState;

  /// Set once the file has been downloaded.
  final String? localPath;

  /// The library row created on import, linking the two views of one file.
  final int? libraryFileId;

  /// True for a Google Docs, Sheets or Slides file: there are no bytes to
  /// fetch, so importing it means asking Drive to render a PDF.
  final bool exportsAsPdf;

  bool get hasKnownSize => !isFolder && sizeBytes > 0;

  /// Lower-case extension without the dot. Empty for a folder or for a native
  /// cloud document, which has no file name extension at all.
  String get extension =>
      isFolder ? '' : p.extension(name).replaceFirst('.', '').toLowerCase();

  /// What this becomes once it is on the device.
  ///
  /// A Google Doc arrives as a PDF regardless of what it is called, which is
  /// why this is not simply [extension].
  String get importedExtension => exportsAsPdf ? 'pdf' : extension;

  /// The name the imported file is written under, with the export extension
  /// appended where the remote name has none.
  String get importedFileName {
    if (!exportsAsPdf) return name;
    return p.extension(name).toLowerCase() == '.pdf' ? name : '$name.pdf';
  }

  /// Whether this app has anything to do with the file.
  ///
  /// Folders are navigable, native cloud documents export to PDF, and anything
  /// else must be a format one of the tools accepts. The browser greys out the
  /// rest rather than hiding them, so a user looking for a file they can see in
  /// Drive is told it is not supported instead of being left to wonder where it
  /// went.
  bool get isImportable {
    if (isFolder) return false;
    if (exportsAsPdf) return true;
    return AppConstants.allSupportedExtensions.contains(extension);
  }

  bool get isPdf => importedExtension == 'pdf';

  /// True where a previous download is still on disk.
  bool get isCached =>
      syncState == CloudSyncState.cached && (localPath ?? '').isNotEmpty;

  CloudEntry copyWith({
    CloudSyncState? syncState,
    String? localPath,
    int? libraryFileId,
  }) => CloudEntry(
    provider: provider,
    remoteId: remoteId,
    name: name,
    isFolder: isFolder,
    parentRemoteId: parentRemoteId,
    sizeBytes: sizeBytes,
    mimeType: mimeType,
    revision: revision,
    remoteModifiedAt: remoteModifiedAt,
    syncState: syncState ?? this.syncState,
    localPath: localPath ?? this.localPath,
    libraryFileId: libraryFileId ?? this.libraryFileId,
    exportsAsPdf: exportsAsPdf,
  );

  /// Google's own document types that Drive can render as a PDF.
  ///
  /// The list is deliberately closed rather than "anything under
  /// `vnd.google-apps.`". A Form, a Site, an Apps Script and a shortcut all
  /// share that prefix and none of them has a printable rendering — asking
  /// Drive to export one returns an error, and offering the row as importable
  /// would be a button that fails.
  static const Set<String> exportableGoogleMimeTypes = <String>{
    'application/vnd.google-apps.document',
    'application/vnd.google-apps.spreadsheet',
    'application/vnd.google-apps.presentation',
    'application/vnd.google-apps.drawing',
  };

  static bool _isGoogleNative(String? mimeType) =>
      exportableGoogleMimeTypes.contains(mimeType);

  @override
  List<Object?> get props => <Object?>[
    provider,
    remoteId,
    name,
    isFolder,
    sizeBytes,
    revision,
    syncState,
    localPath,
  ];
}

/// One step of the browser's path, for the breadcrumb bar.
@immutable
class CloudCrumb extends Equatable {
  const CloudCrumb({required this.remoteId, required this.name});

  /// Null at the provider's root, where there is no folder id to ask for.
  final String? remoteId;

  final String name;

  @override
  List<Object?> get props => <Object?>[remoteId, name];
}

/// One page of a folder listing.
@immutable
class CloudListing extends Equatable {
  const CloudListing({
    required this.entries,
    this.folderId,
    this.nextPageToken,
    this.isFromCache = false,
  });

  static const CloudListing empty = CloudListing(entries: <CloudEntry>[]);

  /// Folders first, then files, each alphabetically — the order a provider is
  /// asked for, and the order the cache re-sorts into so the two agree.
  final List<CloudEntry> entries;

  /// The folder these entries came from, or null for the root.
  final String? folderId;

  /// Opaque continuation token. Non-null means the provider has more.
  final String? nextPageToken;

  /// True when the rows came out of the local cache rather than the network,
  /// which is what lets the browser render instantly and say so.
  final bool isFromCache;

  bool get hasMore => (nextPageToken ?? '').isNotEmpty;

  bool get isEmpty => entries.isEmpty;

  /// Merges the next page onto this one, keeping the ordering rule.
  CloudListing followedBy(CloudListing next) => CloudListing(
    entries: <CloudEntry>[...entries, ...next.entries],
    folderId: folderId,
    nextPageToken: next.nextPageToken,
    isFromCache: isFromCache && next.isFromCache,
  );

  /// Sorts a mixed list into the display order every provider is normalised to.
  static List<CloudEntry> sorted(Iterable<CloudEntry> entries) {
    final List<CloudEntry> list = entries.toList()
      ..sort((CloudEntry a, CloudEntry b) {
        if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return List<CloudEntry>.unmodifiable(list);
  }

  @override
  List<Object?> get props => <Object?>[
    entries,
    folderId,
    nextPageToken,
    isFromCache,
  ];
}
