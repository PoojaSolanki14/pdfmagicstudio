import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import 'cloud_entry.dart';

/// Whether the app can talk to the provider right now.
enum CloudConnection {
  /// Still working out whether a previous session can be picked up. Distinct
  /// from [disconnected] so the browser does not flash a connect prompt for a
  /// third of a second before restoring a session that was there all along.
  restoring,

  /// No grant. The connect prompt is what belongs on screen.
  disconnected,

  /// The interactive consent flow is open.
  connecting,

  connected,
}

/// What the cloud browser is showing.
///
/// One immutable value rather than a handful of flags. The distinction that
/// earns its keep here is between [isLoading] and [isLoadingMore]: the first
/// replaces the list with a spinner, the second appends a row to the bottom of a
/// list the user is already reading, and swapping them is how a folder someone
/// is halfway down suddenly jumps back to the top.
@immutable
class CloudBrowserState extends Equatable {
  const CloudBrowserState({
    required this.provider,
    this.connection = CloudConnection.restoring,
    this.account,
    this.path = const <CloudCrumb>[rootCrumb],
    this.listing = CloudListing.empty,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.failure,
    this.searchTerm = '',
    this.importing = const <String, double>{},
    this.imported = const <String>{},
  });

  /// The provider's own root, which has no id to ask for.
  static const CloudCrumb rootCrumb = CloudCrumb(remoteId: null, name: 'Files');

  final CloudProvider provider;
  final CloudConnection connection;
  final CloudAccount? account;

  /// The folders walked into, root first. Never empty.
  final List<CloudCrumb> path;

  final CloudListing listing;

  /// A first page is being fetched: there is nothing trustworthy to show.
  final bool isLoading;

  /// A further page is being fetched: what is on screen stays.
  final bool isLoadingMore;

  final Failure? failure;

  /// Non-empty means the list is search results rather than a folder.
  final String searchTerm;

  /// Remote ids currently downloading, against how far each has got.
  ///
  /// A fraction rather than a flag: a scanned report is tens of megabytes over a
  /// mobile connection, and a row that spins indefinitely is indistinguishable
  /// from one that has hung. A negative value means the provider did not say how
  /// big the file is — Drive omits the length when it is rendering a Doc as PDF
  /// — which is an honestly indeterminate bar rather than an invented total.
  final Map<String, double> importing;

  /// Remote ids imported during this visit.
  ///
  /// Kept alongside [CloudEntry.isCached], which covers imports from *previous*
  /// visits: the cache row for a file imported a moment ago is written
  /// asynchronously, and a tick that appears two seconds after the download
  /// finishes reads as a bug.
  final Set<String> imported;

  bool get isConnected => connection == CloudConnection.connected;

  bool get isSearching => searchTerm.trim().isNotEmpty;

  bool get isAtRoot => path.length <= 1;

  /// The folder being listed, or null at the root.
  String? get folderId => path.last.remoteId;

  String get folderName => path.last.name;

  List<CloudEntry> get entries => listing.entries;

  bool get isEmpty => !isLoading && failure == null && listing.entries.isEmpty;

  bool get canLoadMore => listing.hasMore && !isLoadingMore && !isLoading;

  bool get isImportingAny => importing.isNotEmpty;

  bool isImporting(CloudEntry entry) => importing.containsKey(entry.remoteId);

  /// 0–1, or null for a transfer with no known size.
  double? importProgressOf(CloudEntry entry) {
    final double? fraction = importing[entry.remoteId];
    return fraction == null || fraction < 0 ? null : fraction.clamp(0.0, 1.0);
  }

  bool isImported(CloudEntry entry) =>
      imported.contains(entry.remoteId) || entry.isCached;

  /// The path with [folder] appended, for navigating into it.
  List<CloudCrumb> pathInto(CloudEntry folder) => <CloudCrumb>[
    ...path,
    CloudCrumb(remoteId: folder.remoteId, name: folder.name),
  ];

  /// The path truncated at [index], for a breadcrumb tap.
  List<CloudCrumb> pathUpTo(int index) =>
      path.sublist(0, (index + 1).clamp(1, path.length));

  CloudBrowserState copyWith({
    CloudConnection? connection,
    CloudAccount? account,
    bool clearAccount = false,
    List<CloudCrumb>? path,
    CloudListing? listing,
    bool? isLoading,
    bool? isLoadingMore,
    Failure? failure,
    bool clearFailure = false,
    String? searchTerm,
    Map<String, double>? importing,
    Set<String>? imported,
  }) => CloudBrowserState(
    provider: provider,
    connection: connection ?? this.connection,
    account: clearAccount ? null : (account ?? this.account),
    path: path ?? this.path,
    listing: listing ?? this.listing,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    failure: clearFailure ? null : (failure ?? this.failure),
    searchTerm: searchTerm ?? this.searchTerm,
    importing: importing ?? this.importing,
    imported: imported ?? this.imported,
  );

  @override
  List<Object?> get props => <Object?>[
    provider,
    connection,
    account,
    path,
    listing,
    isLoading,
    isLoadingMore,
    failure,
    searchTerm,
    importing,
    imported,
  ];
}
