import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/intelligence/data/ai_api_client.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_conversation.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_document.dart';

/// SSE payload parsing for the AI gateway.
///
/// The one part of Phase 10 that cannot be exercised end to end until a service
/// exists, and the part most likely to break on a gateway that frames its events
/// differently than expected — so the shapes are pinned here instead.
///
/// The tolerance being tested is deliberate. A client that handles only the flat
/// framing hangs on a gateway that proxies the model API closely, and one that
/// handles only the nested framing hangs on a gateway that defines its own
/// protocol. Both are real choices a service might make.
String line(Map<String, dynamic> event) => jsonEncode(event);

void main() {
  group('text deltas', () {
    test('reads the flat framing', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{'type': 'text_delta', 'text': 'The lease '}),
      );

      expect(chunk, isA<AiTextChunk>());
      expect((chunk! as AiTextChunk).text, 'The lease ');
    });

    test('reads the nested content_block_delta framing', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'type': 'content_block_delta',
          'delta': <String, dynamic>{'type': 'text_delta', 'text': 'begins'},
        }),
      );

      expect((chunk! as AiTextChunk).text, 'begins');
    });

    test('accepts the alternative spellings of a text field', () {
      for (final String key in <String>['text', 'content', 'answer']) {
        final AiChunk? chunk = AiApiClient.chunkFromLine(
          line(<String, dynamic>{key: 'hello'}),
        );
        expect(chunk, isA<AiTextChunk>(), reason: '$key was not read');
      }
    });

    // Whitespace between words is real content — trimming it would run the
    // answer's words together.
    test('a whitespace-only delta is preserved, not trimmed away', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{'text': ' '}),
      );
      expect((chunk! as AiTextChunk).text, ' ');
    });

    test('an empty delta produces nothing rather than an empty chunk', () {
      expect(
        AiApiClient.chunkFromLine(line(<String, dynamic>{'text': ''})),
        isNull,
      );
    });
  });

  group('citations', () {
    test('reads a citation event', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'type': 'citations',
          'citations': <Map<String, dynamic>>[
            <String, dynamic>{
              'cited_text': 'The term begins on 1 April.',
              'start_page_number': 12,
              'end_page_number': 12,
            },
          ],
        }),
      );

      expect(chunk, isA<AiCitationsChunk>());
      final List<AiCitation> citations = (chunk! as AiCitationsChunk).citations;
      expect(citations, hasLength(1));
      expect(citations.single.label, 'p. 12');
    });

    // One unusable citation must not discard the ones beside it.
    test('an unusable citation is dropped and the rest survive', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'citations': <Object>[
            <String, dynamic>{'cited_text': 'no page here'},
            'not an object',
            <String, dynamic>{'start_page_number': 4},
          ],
        }),
      );

      expect((chunk! as AiCitationsChunk).citations, hasLength(1));
    });

    test('an empty citation list produces nothing', () {
      expect(
        AiApiClient.chunkFromLine(
          line(<String, dynamic>{'citations': <Object>[]}),
        ),
        isNull,
      );
    });
  });

  group('terminal events', () {
    test('a typed done event ends the stream', () {
      expect(
        AiApiClient.chunkFromLine(line(<String, dynamic>{'type': 'done'})),
        isA<AiDoneChunk>(),
      );
      expect(
        AiApiClient.chunkFromLine(
          line(<String, dynamic>{'type': 'message_stop'}),
        ),
        isA<AiDoneChunk>(),
      );
    });

    test('a refusal is terminal and carries its reason', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'type': 'refusal',
          'reason': 'That is outside what I will help with.',
        }),
      );

      expect(chunk, isA<AiRefusalChunk>());
      expect(
        (chunk! as AiRefusalChunk).reason,
        'That is outside what I will help with.',
      );
    });

    test('a refusal signalled by stop_reason is recognised too', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'stop_reason': 'refusal',
          'stop_details': <String, dynamic>{'explanation': 'Declined.'},
        }),
      );

      expect((chunk! as AiRefusalChunk).reason, 'Declined.');
    });

    // A refusal can arrive alongside partial text. Reading it as ordinary text
    // would show the decline as though it were the answer.
    test('a refusal wins over text on the same event', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{
          'type': 'refusal',
          'text': 'Here is how to',
          'reason': 'Declined.',
        }),
      );

      expect(chunk, isA<AiRefusalChunk>());
    });

    test('a refusal with no stated reason still says something', () {
      final AiChunk? chunk = AiApiClient.chunkFromLine(
        line(<String, dynamic>{'type': 'refusal'}),
      );

      expect((chunk! as AiRefusalChunk).reason.trim(), isNotEmpty);
    });
  });

  group('tolerance', () {
    test('a non-JSON payload is skipped rather than throwing', () {
      expect(AiApiClient.chunkFromLine('not json at all'), isNull);
      expect(AiApiClient.chunkFromLine(''), isNull);
    });

    test('a JSON array is skipped rather than misread as an event', () {
      expect(AiApiClient.chunkFromLine('[1, 2, 3]'), isNull);
    });

    test('an event of an unknown type contributes nothing', () {
      expect(
        AiApiClient.chunkFromLine(
          line(<String, dynamic>{'type': 'ping', 'sequence': 4}),
        ),
        isNull,
      );
    });
  });

  group('AiApiClient.isConfigured', () {
    test('a build with no base URL reports the service as unconfigured', () {
      expect(AiApiClient(baseUrl: '').isConfigured, isFalse);
      expect(AiApiClient(baseUrl: '   ').isConfigured, isFalse);
    });

    // A bare host with no scheme cannot be requested, so treating it as
    // configured would offer a button that fails on every press.
    test('a value that is not a usable URL is not configured', () {
      expect(AiApiClient(baseUrl: 'ai.example.test/v1').isConfigured, isFalse);
    });

    test('a proper base URL is configured', () {
      expect(
        AiApiClient(baseUrl: 'https://ai.example.test/v1').isConfigured,
        isTrue,
      );
    });
  });
}
