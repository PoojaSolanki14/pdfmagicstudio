import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/cloud/domain/backup.dart';
import 'package:pdf_magic_studio/features/files/domain/library_file.dart';

/// The half of backup that can be tested without a network.
///
/// [BackupPlan.between] is pure and total by design — two lists in, one decision
/// per document out — precisely so that the interesting reasoning is exercisable
/// without Firebase, an account, or a device. Everything below is a decision the
/// screen shows the user *before* anything moves, so getting one of them wrong
/// means telling somebody their document is backed up when it is not.
LibraryFile local({
  int id = 1,
  String name = 'Report.pdf',
  String? hash = 'hash-1',
  int size = 1024,
  bool favourite = false,
  List<String> tags = const <String>[],
  int lastReadPage = 0,
  bool missing = false,
  String extension = 'pdf',
}) {
  final DateTime now = DateTime(2026, 3, 4, 12);
  return LibraryFile(
    id: id,
    path: '/documents/$name',
    fileName: name,
    extension: extension,
    sizeBytes: size,
    addedAt: now,
    lastOpenedAt: now,
    quickHash: hash,
    isFavourite: favourite,
    tags: tags,
    lastReadPage: lastReadPage,
    isMissing: missing,
  );
}

BackupItem remote({
  String hash = 'hash-1',
  String name = 'Report.pdf',
  int size = 1024,
  String? storagePath = 'users/u/library/hash-1.pdf',
  BackupMetadata metadata = const BackupMetadata(),
}) => BackupItem(
  contentHash: hash,
  fileName: name,
  sizeBytes: size,
  uploadedAt: DateTime(2026, 3, 1),
  metadata: metadata,
  storagePath: storagePath,
);

BackupPlan planFor({
  List<LibraryFile> localFiles = const <LibraryFile>[],
  List<BackupItem> remoteItems = const <BackupItem>[],
  int maxFileSizeBytes = 100 * 1024 * 1024,
  BackupDirection direction = BackupDirection.both,
}) => BackupPlan.between(
  local: localFiles,
  remote: remoteItems,
  maxFileSizeBytes: maxFileSizeBytes,
  direction: direction,
);

void main() {
  group('BackupMetadata', () {
    test('tags are lower-cased, de-duplicated and sorted', () {
      const BackupMetadata metadata = BackupMetadata(
        tags: <String>['Work', ' work ', 'Tax', ''],
      );
      // Two devices that added the same tags in a different order must not look
      // like a difference, or every pass would write metadata forever.
      expect(BackupMetadata.ofLocal(local(tags: metadata.tags)).tags, <String>[
        'tax',
        'work',
      ]);
    });

    // The merge is what makes the whole design conflict-free, so it has to hold
    // the three algebraic properties that let it run on both devices in either
    // order and reach the same answer.
    test('merging is commutative', () {
      const BackupMetadata a = BackupMetadata(
        isFavourite: true,
        tags: <String>['work'],
        lastReadPage: 4,
      );
      const BackupMetadata b = BackupMetadata(
        tags: <String>['tax'],
        lastReadPage: 11,
      );

      expect(a.mergedWith(b), b.mergedWith(a));
    });

    test('merging is idempotent', () {
      const BackupMetadata a = BackupMetadata(
        isFavourite: true,
        tags: <String>['work'],
        lastReadPage: 4,
      );
      expect(a.mergedWith(a), a);
    });

    test('a favourite anywhere wins, and the furthest page read wins', () {
      const BackupMetadata a = BackupMetadata(
        isFavourite: true,
        lastReadPage: 3,
      );
      const BackupMetadata b = BackupMetadata(lastReadPage: 40);

      final BackupMetadata merged = a.mergedWith(b);
      expect(merged.isFavourite, isTrue);
      expect(merged.lastReadPage, 40);
    });

    // The documented cost of a merge with no clock: un-favouriting cannot be
    // distinguished from a device that has never heard of the favourite.
    test('un-favouriting does not survive a merge', () {
      const BackupMetadata cleared = BackupMetadata();
      const BackupMetadata stale = BackupMetadata(isFavourite: true);
      expect(cleared.mergedWith(stale).isFavourite, isTrue);
    });
  });

  group('BackupPlan.between', () {
    test('a local document the cloud has never seen is uploaded', () {
      final BackupPlan plan = planFor(localFiles: <LibraryFile>[local()]);

      expect(plan.uploads, hasLength(1));
      expect(plan.uploads.single.contentHash, 'hash-1');
      expect(plan.bytesToUpload, 1024);
    });

    test('a remote document this device does not have is downloaded', () {
      final BackupPlan plan = planFor(remoteItems: <BackupItem>[remote()]);

      expect(plan.downloads, hasLength(1));
      expect(plan.bytesToDownload, 1024);
    });

    test('a document on both sides with matching metadata is left alone', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local()],
        remoteItems: <BackupItem>[remote()],
      );

      expect(plan.isEmpty, isTrue);
      expect(plan.skipped.single.skipReason, BackupSkipReason.alreadyInSync);
    });

    test('a document on both sides with differing metadata merges only', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(favourite: true)],
        remoteItems: <BackupItem>[
          remote(metadata: const BackupMetadata(tags: <String>['tax'])),
        ],
      );

      expect(plan.metadataOnly, hasLength(1));
      final BackupTask task = plan.metadataOnly.single;
      expect(task.metadata.isFavourite, isTrue);
      expect(task.metadata.tags, <String>['tax']);
      // No document moves for a metadata merge, so nothing should be counted
      // against the transfer figure the user is shown.
      expect(plan.bytesToTransfer, 0);
    });

    // A row whose bytes never finished uploading is not a restorable document.
    // Treating it as one is the failure this whole distinction exists to stop.
    test('a remote row with no bytes is never offered as a download', () {
      final BackupPlan plan = planFor(
        remoteItems: <BackupItem>[remote(storagePath: null)],
      );

      expect(plan.downloads, isEmpty);
      expect(plan.skipped.single.skipReason, BackupSkipReason.noFingerprint);
    });

    test('a local document matching a bytes-less remote row is uploaded', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local()],
        remoteItems: <BackupItem>[remote(storagePath: null)],
      );

      expect(plan.uploads, hasLength(1));
    });

    test('a non-PDF in the library is reported, not uploaded', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(name: 'page.jpg', extension: 'jpg')],
      );

      expect(plan.uploads, isEmpty);
      expect(
        plan.notableSkips.single.skipReason,
        BackupSkipReason.notSupported,
      );
    });

    test('a record whose file has gone is reported, not uploaded', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(missing: true)],
      );

      expect(plan.notableSkips.single.skipReason, BackupSkipReason.notOnDisk);
    });

    // Uploading an unfingerprinted file would create a second copy of something
    // already backed up under a hash the caller failed to compute.
    test('a document with no hash is reported rather than uploaded blind', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(hash: null)],
      );

      expect(plan.uploads, isEmpty);
      expect(
        plan.notableSkips.single.skipReason,
        BackupSkipReason.noFingerprint,
      );
    });

    test('a document over the per-file limit is reported', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(size: 200)],
        maxFileSizeBytes: 100,
      );

      expect(plan.notableSkips.single.skipReason, BackupSkipReason.tooLarge);
    });

    // The size guard is checked last on purpose: a document already backed up
    // from a device with a higher limit is in sync, not too large.
    test('the size limit does not re-flag a document already backed up', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(size: 200)],
        remoteItems: <BackupItem>[remote(size: 200)],
        maxFileSizeBytes: 100,
      );

      expect(plan.notableSkips, isEmpty);
      expect(plan.skipped.single.skipReason, BackupSkipReason.alreadyInSync);
    });

    test('a zero limit means no limit', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(size: 1 << 30)],
        maxFileSizeBytes: 0,
      );

      expect(plan.uploads, hasLength(1));
    });

    // A library can hold the same bytes twice — imported once, produced by a
    // tool a second time. One identity, one task, or the pass uploads it twice.
    test('two library rows with the same bytes produce one task', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[
          local(),
          local(id: 2, name: 'Report (2).pdf'),
        ],
      );

      expect(plan.uploads, hasLength(1));
    });

    test('a remote row already handled locally is not added twice', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local()],
        remoteItems: <BackupItem>[remote()],
      );

      expect(plan.tasks, hasLength(1));
    });
  });

  group('BackupPlan direction', () {
    test('upload-only excludes downloads', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(id: 1, name: 'A.pdf', hash: 'a')],
        remoteItems: <BackupItem>[remote(hash: 'b', name: 'B.pdf')],
        direction: BackupDirection.upload,
      );

      expect(plan.uploads, hasLength(1));
      expect(plan.downloads, isEmpty);
      expect(
        plan.notableSkips.single.skipReason,
        BackupSkipReason.directionExcluded,
      );
    });

    test('download-only excludes uploads', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(id: 1, name: 'A.pdf', hash: 'a')],
        remoteItems: <BackupItem>[remote(hash: 'b', name: 'B.pdf')],
        direction: BackupDirection.download,
      );

      expect(plan.uploads, isEmpty);
      expect(plan.downloads, hasLength(1));
    });

    // Merging metadata moves no document, so neither direction has any reason
    // to suppress it — and suppressing it would make "back up only" quietly
    // fail to record a favourite.
    test('a metadata merge happens in either direction', () {
      for (final BackupDirection direction in <BackupDirection>[
        BackupDirection.upload,
        BackupDirection.download,
      ]) {
        final BackupPlan plan = planFor(
          localFiles: <LibraryFile>[local(favourite: true)],
          remoteItems: <BackupItem>[remote()],
          direction: direction,
        );
        expect(plan.metadataOnly, hasLength(1), reason: direction.name);
      }
    });
  });

  group('BackupPlan.describe', () {
    test('distinguishes an empty library from a synced one', () {
      expect(planFor().describe(), 'Nothing in your library to back up yet');
      expect(
        planFor(
          localFiles: <LibraryFile>[local()],
          remoteItems: <BackupItem>[remote()],
        ).describe(),
        'Everything is already backed up',
      );
    });

    test('names each kind of work', () {
      final BackupPlan plan = planFor(
        localFiles: <LibraryFile>[local(id: 1, name: 'A.pdf', hash: 'a')],
        remoteItems: <BackupItem>[remote(hash: 'b', name: 'B.pdf')],
      );

      expect(plan.describe(), '1 to upload · 1 to download');
    });
  });

  group('BackupSummary', () {
    // Reporting the plan back as though it had all happened is the one thing
    // this screen must never do, so the summary is counted rather than derived.
    test('reports failures alongside successes', () {
      const BackupSummary summary = BackupSummary(uploaded: 38, failed: 3);
      expect(summary.describe(), '38 uploaded, 3 failed');
      expect(summary.hasFailures, isTrue);
    });

    test('distinguishes nothing to do from everything up to date', () {
      expect(const BackupSummary().describe(), 'Nothing to back up');
      expect(
        const BackupSummary(skipped: 4).describe(),
        'Everything was already up to date',
      );
    });

    test('plus accumulates without losing the finish time', () {
      final DateTime finished = DateTime(2026, 5, 1);
      final BackupSummary summary = const BackupSummary()
          .completedAt(finished)
          .plus(uploaded: 2, bytesTransferred: 500)
          .plus(uploaded: 1, bytesTransferred: 250);

      expect(summary.uploaded, 3);
      expect(summary.bytesTransferred, 750);
      expect(summary.finishedAt, finished);
    });
  });
}
