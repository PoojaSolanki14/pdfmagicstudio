import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/cloud/data/firebase_backup_repository.dart';
import 'package:pdf_magic_studio/features/cloud/domain/backup.dart';

/// The Firestore row shape, pinned without Firebase.
///
/// A row written by a future version of the app, or half-written by an
/// interrupted upload, must degrade to "not restorable" rather than throw and
/// take the whole manifest with it. That is the property under test here, along
/// with the round trip that keeps a backup readable by the device that made it.
void main() {
  final BackupItem item = BackupItem(
    contentHash: 'abc123',
    fileName: 'Report.pdf',
    sizeBytes: 4096,
    uploadedAt: DateTime(2026, 4, 1, 9, 30),
    pageCount: 12,
    metadata: const BackupMetadata(
      isFavourite: true,
      tags: <String>['tax', 'work'],
      lastReadPage: 5,
    ),
    storagePath: 'users/u1/library/abc123.pdf',
    uploadedFromDevice: 'Android',
  );

  group('round trip', () {
    test('a written row reads back as the same item', () {
      final BackupItem? restored = FirebaseBackupRepository.itemFromJson(
        item.contentHash,
        FirebaseBackupRepository.jsonFor(item),
      );

      expect(restored, isNotNull);
      expect(restored, item);
      expect(restored!.pageCount, 12);
      expect(restored.uploadedFromDevice, 'Android');
      // Written as epoch millis and read back local: the same instant, whatever
      // zone the restoring device is in.
      expect(restored.uploadedAt.toUtc(), item.uploadedAt.toUtc());
    });

    test('metadata survives intact', () {
      final BackupItem restored = FirebaseBackupRepository.itemFromJson(
        item.contentHash,
        FirebaseBackupRepository.jsonFor(item),
      )!;

      expect(restored.metadata.isFavourite, isTrue);
      expect(restored.metadata.tags, <String>['tax', 'work']);
      expect(restored.metadata.lastReadPage, 5);
    });

    test('the metadata-only write carries exactly the three merged fields', () {
      final Map<String, dynamic> json =
          FirebaseBackupRepository.metadataJsonFor(item.metadata);

      // Anything more would overwrite facts belonging to the device that
      // uploaded the bytes — its size, its storage path, its identity.
      expect(json.keys.toSet(), <String>{
        'isFavourite',
        'tags',
        'lastReadPage',
      });
    });
  });

  group('tolerance', () {
    test('an empty row still produces a listable, non-restorable item', () {
      final BackupItem? restored = FirebaseBackupRepository.itemFromJson(
        'hash',
        <String, dynamic>{},
      );

      expect(restored, isNotNull);
      expect(restored!.fileName, 'Document.pdf');
      expect(restored.sizeBytes, 0);
      expect(restored.hasBytes, isFalse);
    });

    // A row whose upload never finished has no storage path. Treating it as
    // restorable is the failure `hasBytes` exists to prevent.
    test('a blank storage path is not bytes', () {
      for (final Object? value in <Object?>[null, '', 0]) {
        final BackupItem restored = FirebaseBackupRepository.itemFromJson(
          'hash',
          <String, dynamic>{'storagePath': value},
        )!;
        expect(restored.hasBytes, isFalse, reason: '$value');
      }
    });

    test('a row with no id is dropped', () {
      expect(
        FirebaseBackupRepository.itemFromJson('  ', <String, dynamic>{}),
        isNull,
      );
    });

    // Epoch zero rather than "now": a row with no timestamp sorts to the bottom
    // of a recency list instead of the top, which is the honest place for a fact
    // nobody recorded.
    test('a missing timestamp becomes the epoch, not the present', () {
      final BackupItem restored = FirebaseBackupRepository.itemFromJson(
        'hash',
        <String, dynamic>{'uploadedAt': 'yesterday'},
      )!;

      expect(restored.uploadedAt.millisecondsSinceEpoch, 0);
    });

    test('a numeric field arriving as a string is still read', () {
      final BackupItem restored = FirebaseBackupRepository.itemFromJson(
        'hash',
        <String, dynamic>{'sizeBytes': '2048', 'lastReadPage': '7'},
      )!;

      expect(restored.sizeBytes, 2048);
      expect(restored.metadata.lastReadPage, 7);
    });

    test('a malformed tags list contributes only its usable entries', () {
      final BackupItem restored = FirebaseBackupRepository.itemFromJson(
        'hash',
        <String, dynamic>{
          'tags': <Object?>['work', 42, null, '  ', 'tax'],
        },
      )!;

      expect(restored.metadata.tags, <String>['work', 'tax']);
    });

    test('a non-list tags field does not throw', () {
      final BackupItem restored = FirebaseBackupRepository.itemFromJson(
        'hash',
        <String, dynamic>{'tags': 'work'},
      )!;

      expect(restored.metadata.tags, isEmpty);
    });
  });

  group('storage paths', () {
    // The object name is the content hash, so re-uploading identical bytes
    // overwrites one object rather than accumulating copies.
    test('are keyed on the account and the content hash', () {
      expect(
        FirebaseBackupRepository.storagePathFor('user-1', 'abc123'),
        'users/user-1/library/abc123.pdf',
      );
    });

    test('two accounts never collide on the same document', () {
      expect(
        FirebaseBackupRepository.storagePathFor('a', 'h'),
        isNot(FirebaseBackupRepository.storagePathFor('b', 'h')),
      );
    });
  });
}
