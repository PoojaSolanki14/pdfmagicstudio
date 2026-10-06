import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/database/entities/cloud_cache_entity.dart';
import 'package:pdf_magic_studio/features/cloud/data/google_drive_client.dart';
import 'package:pdf_magic_studio/features/cloud/domain/cloud_entry.dart';

/// Response parsing for Drive's `files.list`.
///
/// The part of the client most likely to break on a payload that differs
/// slightly from what was expected, and the only part testable without an
/// account. The tolerance being pinned here is deliberate: one unusable row in a
/// page of a hundred must cost that row, not the other ninety-nine.
void main() {
  group('GoogleDriveClient.entryFrom', () {
    test('reads the canonical shape', () {
      final CloudEntry? file = GoogleDriveClient.entryFrom(<String, dynamic>{
        'id': 'abc',
        'name': 'Report.pdf',
        'mimeType': 'application/pdf',
        'size': '2048',
        'modifiedTime': '2026-02-01T10:30:00.000Z',
        'parents': <String>['parent-1'],
        'headRevisionId': 'rev-9',
      });

      expect(file, isNotNull);
      expect(file!.remoteId, 'abc');
      expect(file.name, 'Report.pdf');
      expect(file.isFolder, isFalse);
      expect(file.sizeBytes, 2048);
      expect(file.parentRemoteId, 'parent-1');
      expect(file.revision, 'rev-9');
      expect(file.remoteModifiedAt, isNotNull);
      expect(file.provider, CloudProvider.googleDrive);
    });

    test('recognises a folder by its mime type', () {
      final CloudEntry? folder = GoogleDriveClient.entryFrom(<String, dynamic>{
        'id': 'f1',
        'name': 'Work',
        'mimeType': 'application/vnd.google-apps.folder',
      });

      expect(folder!.isFolder, isTrue);
      expect(folder.exportsAsPdf, isFalse);
    });

    test('marks a Google document as exporting to PDF', () {
      final CloudEntry? doc = GoogleDriveClient.entryFrom(<String, dynamic>{
        'id': 'd1',
        'name': 'Minutes',
        'mimeType': 'application/vnd.google-apps.document',
      });

      expect(doc!.exportsAsPdf, isTrue);
      expect(doc.importedFileName, 'Minutes.pdf');
    });

    // `size` is a *string* in the v3 JSON — a 64-bit count that would lose
    // precision as a JSON number — but a server that sends it as a number must
    // not produce a listing where every file reads as empty.
    test('accepts a size as a string or a number, and absent as zero', () {
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{
          'id': 'a',
          'size': '900',
        })!.sizeBytes,
        900,
      );
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{
          'id': 'a',
          'size': 900,
        })!.sizeBytes,
        900,
      );
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{'id': 'a'})!.sizeBytes,
        0,
      );
    });

    // A row that cannot be opened is worse than no row: it is a tap target that
    // fails.
    test('a row with no id is dropped', () {
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{'name': 'Orphan.pdf'}),
        isNull,
      );
      expect(GoogleDriveClient.entryFrom(<String, dynamic>{'id': ''}), isNull);
    });

    test('a row with no usable name still renders as something tappable', () {
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{'id': 'a'})!.name,
        'Untitled',
      );
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{
          'id': 'a',
          'name': '   ',
        })!.name,
        'Untitled',
      );
    });

    test('an unparseable date becomes null rather than throwing', () {
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{
          'id': 'a',
          'modifiedTime': 'sometime last week',
        })!.remoteModifiedAt,
        isNull,
      );
    });

    test('an empty parents array leaves the parent unset', () {
      expect(
        GoogleDriveClient.entryFrom(<String, dynamic>{
          'id': 'a',
          'parents': <String>[],
        })!.parentRemoteId,
        isNull,
      );
    });
  });

  group('GoogleDriveClient.listingFrom', () {
    test('sorts folders first and keeps the continuation token', () {
      final CloudListing listing = GoogleDriveClient.listingFrom(
        <String, dynamic>{
          'nextPageToken': 'page-2',
          'files': <Map<String, dynamic>>[
            <String, dynamic>{'id': '1', 'name': 'zeta.pdf'},
            <String, dynamic>{
              'id': '2',
              'name': 'Work',
              'mimeType': 'application/vnd.google-apps.folder',
            },
            <String, dynamic>{'id': '3', 'name': 'alpha.pdf'},
          ],
        },
        folderId: 'f1',
      );

      expect(listing.entries.map((CloudEntry e) => e.name), <String>[
        'Work',
        'alpha.pdf',
        'zeta.pdf',
      ]);
      expect(listing.hasMore, isTrue);
      expect(listing.folderId, 'f1');
    });

    test('one unusable row does not lose the rest of the page', () {
      final CloudListing listing = GoogleDriveClient.listingFrom(
        <String, dynamic>{
          'files': <Object>[
            <String, dynamic>{'name': 'no id'},
            'not an object',
            <String, dynamic>{'id': '2', 'name': 'Good.pdf'},
          ],
        },
      );

      expect(listing.entries, hasLength(1));
      expect(listing.entries.single.name, 'Good.pdf');
    });

    test('a body with no files is an empty listing, not a failure', () {
      expect(
        GoogleDriveClient.listingFrom(<String, dynamic>{}).isEmpty,
        isTrue,
      );
      expect(
        GoogleDriveClient.listingFrom(<String, dynamic>{
          'files': 'unexpected',
        }).isEmpty,
        isTrue,
      );
    });

    test('an empty continuation token does not claim there is more', () {
      expect(
        GoogleDriveClient.listingFrom(<String, dynamic>{
          'nextPageToken': '',
          'files': <Map<String, dynamic>>[],
        }).hasMore,
        isFalse,
      );
    });
  });

  group('GoogleDriveClient scope', () {
    // `drive.file` would avoid Google's verification requirements and is
    // useless for a browser: it only ever sees files this app itself created,
    // which is an empty folder. Pinned so a well-meaning narrowing is a test
    // failure rather than a silently empty Drive.
    test('the read-only Drive scope is what is requested', () {
      expect(
        GoogleDriveClient.scope,
        'https://www.googleapis.com/auth/drive.readonly',
      );
      expect(GoogleDriveClient.scopes, <String>[GoogleDriveClient.scope]);
    });
  });
}
