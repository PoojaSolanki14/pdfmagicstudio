import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/features/intelligence/data/ai_api_client.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_document.dart';

/// The non-streamed response shapes, pinned without a server.
void main() {
  AiDocument prepared(Map<String, dynamic> json) =>
      AiApiClient.documentFromJson(
        json,
        contentHash: 'hash-1',
        fileName: 'Lease.pdf',
        pageCount: 20,
        characterCount: 48000,
      );

  group('documentFromJson', () {
    test('reads the handle and carries the client-known fields through', () {
      final AiDocument document = prepared(<String, dynamic>{
        'handle': 'doc_abc123',
        'expires_at': '2026-08-01T10:00:00.000Z',
      });

      expect(document.handle, 'doc_abc123');
      expect(document.contentHash, 'hash-1');
      expect(document.fileName, 'Lease.pdf');
      expect(document.pageCount, 20);
      expect(document.characterCount, 48000);
      expect(document.expiresAt, isNotNull);
    });

    test('accepts the alternative spellings of a handle', () {
      for (final String key in <String>['handle', 'document_id', 'id']) {
        expect(
          prepared(<String, dynamic>{key: 'doc_1'}).handle,
          'doc_1',
          reason: '$key was not read',
        );
      }
    });

    // Without a handle there is nothing to ask against, so this is the one
    // field the gateway must supply — failing loudly beats a handle of '' that
    // 404s on the first question.
    test('a response with no handle is a failure, not an empty handle', () {
      expect(
        () => prepared(<String, dynamic>{}),
        throwsA(isA<NetworkFailure>()),
      );
      expect(
        () => prepared(<String, dynamic>{'handle': '  '}),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('an unparseable expiry becomes null rather than throwing', () {
      expect(
        prepared(<String, dynamic>{
          'handle': 'doc_1',
          'expires_at': 'next Tuesday',
        }).expiresAt,
        isNull,
      );
    });

    test('a response with no expiry leaves the handle un-expiring', () {
      final AiDocument document = prepared(<String, dynamic>{
        'handle': 'doc_1',
      });
      expect(document.expiresAt, isNull);
      expect(document.isExpired, isFalse);
    });
  });

  group('taskResponseFromJson', () {
    test('reads a prose answer with its citations', () {
      final AiTaskResponse response = AiApiClient.taskResponseFromJson(
        <String, dynamic>{
          'text': 'The lease runs for five years.',
          'citations': <Map<String, dynamic>>[
            <String, dynamic>{'start_page_number': 3, 'end_page_number': 4},
          ],
          'note': 'Two pages held no readable text.',
        },
      );

      expect(response.text, 'The lease runs for five years.');
      expect(response.citations, hasLength(1));
      expect(response.citations.single.label, 'pp. 3–4');
      expect(response.note, 'Two pages held no readable text.');
      expect(response.wasRefused, isFalse);
    });

    test('reads inline files', () {
      final AiTaskResponse response = AiApiClient.taskResponseFromJson(
        <String, dynamic>{
          'files': <Map<String, dynamic>>[
            <String, dynamic>{
              'file_name': 'schedule.csv',
              'content': 'a,b\n1,2\n',
            },
          ],
        },
      );

      expect(response.artefacts, hasLength(1));
      expect(response.artefacts.single.fileName, 'schedule.csv');
      expect(response.artefacts.single.content, 'a,b\n1,2\n');
    });

    test('a file with no content is dropped rather than written empty', () {
      final AiTaskResponse response = AiApiClient.taskResponseFromJson(
        <String, dynamic>{
          'files': <Object>[
            <String, dynamic>{'file_name': 'empty.csv'},
            'not an object',
            <String, dynamic>{'content': 'a,b\n'},
          ],
        },
      );

      expect(response.artefacts, hasLength(1));
      // A file the gateway did not name still gets a usable one.
      expect(response.artefacts.single.fileName, 'table.csv');
    });

    // A refusal short-circuits everything else: showing a partial answer beside
    // a decline would present the decline as though it were the result.
    test('a refusal is read before anything else on the response', () {
      final AiTaskResponse response = AiApiClient.taskResponseFromJson(
        <String, dynamic>{
          'stop_reason': 'refusal',
          'stop_details': <String, dynamic>{'explanation': 'Declined.'},
          'text': 'Here is how to',
        },
      );

      expect(response.wasRefused, isTrue);
      expect(response.refusalReason, 'Declined.');
      expect(response.text, isEmpty);
    });

    test('an empty response carries nothing rather than throwing', () {
      final AiTaskResponse response = AiApiClient.taskResponseFromJson(
        <String, dynamic>{},
      );

      expect(response.text, isEmpty);
      expect(response.citations, isEmpty);
      expect(response.artefacts, isEmpty);
      expect(response.wasRefused, isFalse);
    });

    test('a blank note is not shown as a note', () {
      expect(
        AiApiClient.taskResponseFromJson(<String, dynamic>{
          'text': 'x',
          'note': '   ',
        }).note,
        isNull,
      );
    });
  });
}
