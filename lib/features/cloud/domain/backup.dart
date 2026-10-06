import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../files/domain/library_file.dart';

/// The document metadata that travels with a backup.
///
/// Three fields, chosen because they are the ones a user would be annoyed to
/// re-enter on a new device and the ones that can legitimately differ between
/// two devices holding the same bytes.
///
/// **They merge rather than overwrite**, and that is the deliberate part.
/// Last-write-wins needs a clock, and the only clocks available here are
/// `lastOpenedAt` — which merely opening a file bumps — and the server's write
/// time, which says when a device last synced rather than when the user last
/// changed their mind. Neither answers "which of these two is the intent". So
/// instead: a favourite anywhere is a favourite, tags union, and the furthest
/// page read wins.
///
/// The cost is stated in the UI rather than hidden: un-favouriting and removing
/// a tag are local-only, because there is no way to tell them apart from a
/// device that has simply never heard of the change.
@immutable
class BackupMetadata extends Equatable {
  const BackupMetadata({
    this.isFavourite = false,
    this.tags = const <String>[],
    this.lastReadPage = 0,
  });

  factory BackupMetadata.ofLocal(LibraryFile file) => BackupMetadata(
    isFavourite: file.isFavourite,
    tags: _normalisedTags(file.tags),
    lastReadPage: file.lastReadPage,
  );

  final bool isFavourite;

  /// Lower-cased, de-duplicated and sorted, so two devices that added the same
  /// tags in a different order do not look like a difference.
  final List<String> tags;

  final int lastReadPage;

  /// The union of two sides. Commutative and idempotent, which is what makes it
  /// safe to run on both devices in either order and get the same answer.
  BackupMetadata mergedWith(BackupMetadata other) => BackupMetadata(
    isFavourite: isFavourite || other.isFavourite,
    tags: _normalisedTags(<String>[...tags, ...other.tags]),
    lastReadPage: lastReadPage > other.lastReadPage
        ? lastReadPage
        : other.lastReadPage,
  );

  static List<String> _normalisedTags(Iterable<String> raw) {
    final Set<String> unique = <String>{
      for (final String tag in raw)
        if (tag.trim().isNotEmpty) tag.trim().toLowerCase(),
    };
    final List<String> sorted = unique.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }

  @override
  List<Object?> get props => <Object?>[isFavourite, tags, lastReadPage];
}

/// One document as the backup knows it.
///
/// [contentHash] is the identity, not the file name and not a path. Two devices
/// name the same report differently and store it in different directories; the
/// bytes are the only thing they agree on. It is also what makes the whole
/// design conflict-free for content: this app never edits a document in place —
/// every tool writes a new file — so a "changed" document is simply a different
/// one, and there is no case where two devices hold different bytes under one
/// identity.
@immutable
class BackupItem extends Equatable {
  const BackupItem({
    required this.contentHash,
    required this.fileName,
    required this.sizeBytes,
    required this.uploadedAt,
    this.pageCount,
    this.metadata = const BackupMetadata(),
    this.storagePath,
    this.uploadedFromDevice,
  });

  /// `FileSystemService.quickHash` of the document. Doubles as the Firestore
  /// document id and the Storage object name, so a re-upload of the same bytes
  /// is idempotent rather than a second copy.
  final String contentHash;

  /// The name it had on the device that uploaded it. Purely for display and for
  /// naming the file on restore.
  final String fileName;

  final int sizeBytes;
  final DateTime uploadedAt;
  final int? pageCount;
  final BackupMetadata metadata;

  /// Object path in cloud storage. Null on an item whose metadata row exists
  /// but whose bytes did not finish uploading — which is a state the plan must
  /// treat as "not backed up" rather than as a restorable document.
  final String? storagePath;

  /// Free-text device label, so the restore list can say where something came
  /// from. Never an identifier that outlives the install.
  final String? uploadedFromDevice;

  bool get hasBytes => (storagePath ?? '').isNotEmpty;

  BackupItem copyWith({
    BackupMetadata? metadata,
    String? storagePath,
    DateTime? uploadedAt,
  }) => BackupItem(
    contentHash: contentHash,
    fileName: fileName,
    sizeBytes: sizeBytes,
    uploadedAt: uploadedAt ?? this.uploadedAt,
    pageCount: pageCount,
    metadata: metadata ?? this.metadata,
    storagePath: storagePath ?? this.storagePath,
    uploadedFromDevice: uploadedFromDevice,
  );

  @override
  List<Object?> get props => <Object?>[
    contentHash,
    fileName,
    sizeBytes,
    pageCount,
    metadata,
    storagePath,
  ];
}

/// Which way a sync pass is allowed to move data.
enum BackupDirection {
  /// Upload what is missing remotely and download what is missing locally.
  both('Back up and restore'),

  /// Only send. What the automatic pass does, because pulling documents onto a
  /// device without the user asking is a surprise, not a feature.
  upload('Back up only'),

  /// Only fetch. What "Restore" runs.
  download('Restore only');

  const BackupDirection(this.label);

  final String label;

  bool get allowsUpload => this != BackupDirection.download;

  bool get allowsDownload => this != BackupDirection.upload;
}

/// What a sync pass decided to do about one document.
enum BackupAction {
  /// Bytes and metadata go up.
  upload,

  /// Bytes and metadata come down.
  download,

  /// Both sides already hold the bytes; only the merged metadata needs writing.
  mergeMetadata,

  /// Nothing to do, for a reason the UI can name.
  skip,
}

/// Why a document was left alone. Every one of these is reportable — a backup
/// that silently omits three files is worse than one that says which.
enum BackupSkipReason {
  alreadyInSync('Already backed up'),
  tooLarge('Larger than the per-file limit'),
  notOnDisk('The file is no longer on this device'),
  notSupported('Not a PDF'),
  noFingerprint('Could not be fingerprinted'),
  directionExcluded('Outside this pass');

  const BackupSkipReason(this.label);

  final String label;
}

/// One document's worth of work.
@immutable
class BackupTask extends Equatable {
  const BackupTask({
    required this.action,
    required this.contentHash,
    required this.fileName,
    required this.sizeBytes,
    required this.metadata,
    this.local,
    this.remote,
    this.skipReason,
  });

  final BackupAction action;
  final String contentHash;
  final String fileName;
  final int sizeBytes;

  /// The merged metadata this document should end up with on both sides.
  final BackupMetadata metadata;

  final LibraryFile? local;
  final BackupItem? remote;

  /// Set only when [action] is [BackupAction.skip].
  final BackupSkipReason? skipReason;

  bool get isWork => action != BackupAction.skip;

  /// True when this task moves bytes rather than only a metadata row.
  bool get movesBytes =>
      action == BackupAction.upload || action == BackupAction.download;

  @override
  List<Object?> get props => <Object?>[
    action,
    contentHash,
    fileName,
    sizeBytes,
    metadata,
    skipReason,
  ];
}

/// What one sync pass would do, worked out before any of it happens.
///
/// Pure and total: it takes two lists and produces a decision per document,
/// throwing nothing and touching nothing. That is what lets the screen show the
/// user exactly what is about to move — how many files, how many megabytes, and
/// what is being left out and why — before they commit to it on a metered
/// connection. It is also what makes the interesting half of this feature
/// testable without Firebase.
@immutable
class BackupPlan extends Equatable {
  const BackupPlan(this.tasks);

  static const BackupPlan empty = BackupPlan(<BackupTask>[]);

  /// Decides, per document, what should happen.
  ///
  /// Documents are matched by content hash. A local file with no hash cannot be
  /// matched at all and is reported rather than uploaded blind, because
  /// uploading it would create a second copy of something already backed up
  /// under a hash the caller failed to compute.
  static BackupPlan between({
    required List<LibraryFile> local,
    required List<BackupItem> remote,
    required int maxFileSizeBytes,
    BackupDirection direction = BackupDirection.both,
  }) {
    final Map<String, BackupItem> remoteByHash = <String, BackupItem>{
      for (final BackupItem item in remote)
        if (item.contentHash.isNotEmpty) item.contentHash: item,
    };

    final List<BackupTask> tasks = <BackupTask>[];
    final Set<String> handled = <String>{};

    for (final LibraryFile file in local) {
      final BackupTask? task = _taskForLocal(
        file,
        remoteByHash,
        maxFileSizeBytes: maxFileSizeBytes,
        direction: direction,
      );
      if (task == null) continue;

      // A library can hold the same bytes twice — imported once, produced by a
      // tool a second time. One identity, one task.
      if (!handled.add(task.contentHash)) continue;
      tasks.add(task);
    }

    for (final BackupItem item in remote) {
      if (item.contentHash.isEmpty || handled.contains(item.contentHash)) {
        continue;
      }
      handled.add(item.contentHash);

      tasks.add(
        BackupTask(
          action: direction.allowsDownload && item.hasBytes
              ? BackupAction.download
              : BackupAction.skip,
          contentHash: item.contentHash,
          fileName: item.fileName,
          sizeBytes: item.sizeBytes,
          metadata: item.metadata,
          remote: item,
          skipReason: !item.hasBytes
              ? BackupSkipReason.noFingerprint
              : direction.allowsDownload
              ? null
              : BackupSkipReason.directionExcluded,
        ),
      );
    }

    return BackupPlan(List<BackupTask>.unmodifiable(tasks));
  }

  static BackupTask? _taskForLocal(
    LibraryFile file,
    Map<String, BackupItem> remoteByHash, {
    required int maxFileSizeBytes,
    required BackupDirection direction,
  }) {
    final String hash = (file.quickHash ?? '').trim();
    final BackupMetadata localMeta = BackupMetadata.ofLocal(file);

    BackupTask skip(BackupSkipReason reason) => BackupTask(
      action: BackupAction.skip,
      contentHash: hash,
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      metadata: localMeta,
      local: file,
      remote: hash.isEmpty ? null : remoteByHash[hash],
      skipReason: reason,
    );

    // Not a PDF: the library can hold other things a tool produced, and the
    // backup is of documents, not of the output folder.
    if (!file.isPdf) return skip(BackupSkipReason.notSupported);

    // A row whose file has gone. Uploading is impossible and reporting it is
    // useful — it is usually the first the user hears of it.
    if (file.isMissing) return skip(BackupSkipReason.notOnDisk);

    if (hash.isEmpty) return skip(BackupSkipReason.noFingerprint);

    final BackupItem? remote = remoteByHash[hash];

    if (remote != null && remote.hasBytes) {
      final BackupMetadata merged = localMeta.mergedWith(remote.metadata);
      final bool needsWrite = merged != localMeta || merged != remote.metadata;

      return BackupTask(
        action: needsWrite ? BackupAction.mergeMetadata : BackupAction.skip,
        contentHash: hash,
        fileName: remote.fileName,
        sizeBytes: remote.sizeBytes,
        metadata: merged,
        local: file,
        remote: remote,
        skipReason: needsWrite ? null : BackupSkipReason.alreadyInSync,
      );
    }

    if (!direction.allowsUpload) {
      return skip(BackupSkipReason.directionExcluded);
    }

    // Checked last of the upload guards so that a document already backed up
    // from a device with a higher limit is not reported as too large here.
    if (maxFileSizeBytes > 0 && file.sizeBytes > maxFileSizeBytes) {
      return skip(BackupSkipReason.tooLarge);
    }

    return BackupTask(
      action: BackupAction.upload,
      contentHash: hash,
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      metadata: remote == null
          ? localMeta
          : localMeta.mergedWith(remote.metadata),
      local: file,
      remote: remote,
    );
  }

  final List<BackupTask> tasks;

  List<BackupTask> get uploads => _where(BackupAction.upload);

  List<BackupTask> get downloads => _where(BackupAction.download);

  List<BackupTask> get metadataOnly => _where(BackupAction.mergeMetadata);

  List<BackupTask> get skipped => _where(BackupAction.skip);

  /// Skips worth telling the user about. "Already backed up" is not one —
  /// listing forty of those buries the two that failed a size limit.
  List<BackupTask> get notableSkips => skipped
      .where((BackupTask t) => t.skipReason != BackupSkipReason.alreadyInSync)
      .toList(growable: false);

  List<BackupTask> get work =>
      tasks.where((BackupTask t) => t.isWork).toList(growable: false);

  bool get isEmpty => work.isEmpty;

  bool get isNotEmpty => !isEmpty;

  int get bytesToUpload => _bytes(uploads);

  int get bytesToDownload => _bytes(downloads);

  int get bytesToTransfer => bytesToUpload + bytesToDownload;

  /// One line for the action bar: what pressing the button will do.
  String describe() {
    if (isEmpty) {
      return skipped.isEmpty
          ? 'Nothing in your library to back up yet'
          : 'Everything is already backed up';
    }

    final List<String> parts = <String>[
      if (uploads.isNotEmpty) '${uploads.length} to upload',
      if (downloads.isNotEmpty) '${downloads.length} to download',
      if (metadataOnly.isNotEmpty) '${metadataOnly.length} to update',
    ];
    return parts.join(' · ');
  }

  List<BackupTask> _where(BackupAction action) =>
      tasks.where((BackupTask t) => t.action == action).toList(growable: false);

  static int _bytes(List<BackupTask> tasks) =>
      tasks.fold(0, (int sum, BackupTask t) => sum + t.sizeBytes);

  @override
  List<Object?> get props => <Object?>[tasks];
}

/// What a finished pass actually did.
///
/// Counted rather than inferred from the plan: a pass can fail part-way, and
/// reporting the plan back as though it had all happened is the one thing this
/// screen must never do.
@immutable
class BackupSummary extends Equatable {
  const BackupSummary({
    this.uploaded = 0,
    this.downloaded = 0,
    this.metadataUpdated = 0,
    this.failed = 0,
    this.skipped = 0,
    this.bytesTransferred = 0,
    this.finishedAt,
  });

  final int uploaded;
  final int downloaded;
  final int metadataUpdated;
  final int failed;
  final int skipped;
  final int bytesTransferred;
  final DateTime? finishedAt;

  bool get didNothing =>
      uploaded == 0 && downloaded == 0 && metadataUpdated == 0 && failed == 0;

  bool get hasFailures => failed > 0;

  BackupSummary plus({
    int uploaded = 0,
    int downloaded = 0,
    int metadataUpdated = 0,
    int failed = 0,
    int skipped = 0,
    int bytesTransferred = 0,
  }) => BackupSummary(
    uploaded: this.uploaded + uploaded,
    downloaded: this.downloaded + downloaded,
    metadataUpdated: this.metadataUpdated + metadataUpdated,
    failed: this.failed + failed,
    skipped: this.skipped + skipped,
    bytesTransferred: this.bytesTransferred + bytesTransferred,
    finishedAt: finishedAt,
  );

  BackupSummary completedAt(DateTime moment) => BackupSummary(
    uploaded: uploaded,
    downloaded: downloaded,
    metadataUpdated: metadataUpdated,
    failed: failed,
    skipped: skipped,
    bytesTransferred: bytesTransferred,
    finishedAt: moment,
  );

  /// A sentence, not a table. Reports failures even when most of the pass
  /// worked, because "Backed up 38 documents" beside three silent losses is the
  /// kind of half-truth that costs someone a file.
  String describe() {
    if (didNothing) {
      return skipped > 0
          ? 'Everything was already up to date'
          : 'Nothing to back up';
    }

    final List<String> parts = <String>[
      if (uploaded > 0) '$uploaded uploaded',
      if (downloaded > 0) '$downloaded restored',
      if (metadataUpdated > 0) '$metadataUpdated updated',
      if (failed > 0) '$failed failed',
    ];
    return parts.join(', ');
  }

  @override
  List<Object?> get props => <Object?>[
    uploaded,
    downloaded,
    metadataUpdated,
    failed,
    skipped,
    bytesTransferred,
    finishedAt,
  ];
}

/// How much room the account has left, as the service reports it.
@immutable
class BackupQuota extends Equatable {
  const BackupQuota({required this.usedBytes, required this.itemCount});

  static const BackupQuota unknown = BackupQuota(usedBytes: 0, itemCount: 0);

  final int usedBytes;
  final int itemCount;

  @override
  List<Object?> get props => <Object?>[usedBytes, itemCount];
}
