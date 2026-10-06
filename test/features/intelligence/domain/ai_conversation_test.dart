import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_conversation.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_document.dart';

void main() {
  group('AiCitation', () {
    test('reads a single-page citation', () {
      final AiCitation? citation = AiCitation.fromJson(<String, dynamic>{
        'cited_text': 'The term begins on 1 April.',
        'start_page_number': 12,
        'end_page_number': 12,
      });

      expect(citation, isNotNull);
      expect(citation!.startPage, 12);
      expect(citation.spansPages, isFalse);
      expect(citation.label, 'p. 12');
    });

    test('reads a citation spanning pages', () {
      final AiCitation citation = AiCitation.fromJson(<String, dynamic>{
        'start_page_number': 12,
        'end_page_number': 14,
      })!;

      expect(citation.spansPages, isTrue);
      expect(citation.label, 'pp. 12–14');
    });

    // The gateway reports pages as printed, 1-indexed; the viewer takes a
    // 0-indexed position. Getting this wrong by one is the classic way a
    // citation lands on the wrong page, so the conversion happens in one place.
    test('converts a printed page number to a viewer index', () {
      expect(
        AiCitation.fromJson(<String, dynamic>{
          'start_page_number': 1,
        })!.pageIndex,
        0,
      );
      expect(
        AiCitation.fromJson(<String, dynamic>{
          'start_page_number': 12,
        })!.pageIndex,
        11,
      );
    });

    // A chip that goes nowhere is worse than no chip: the user only discovers
    // it is broken after tapping it.
    test('a citation with no usable page is dropped', () {
      expect(AiCitation.fromJson(<String, dynamic>{'cited_text': 'x'}), isNull);
      expect(
        AiCitation.fromJson(<String, dynamic>{'start_page_number': 0}),
        isNull,
      );
      expect(
        AiCitation.fromJson(<String, dynamic>{'start_page_number': 'twelve'}),
        isNull,
      );
    });

    test('accepts the alternative spellings of a page field', () {
      for (final String key in <String>[
        'start_page_number',
        'startPage',
        'page',
      ]) {
        expect(
          AiCitation.fromJson(<String, dynamic>{key: 7})?.startPage,
          7,
          reason: '$key was not read',
        );
      }
    });

    test('an end page before the start is clamped rather than inverted', () {
      final AiCitation citation = AiCitation.fromJson(<String, dynamic>{
        'start_page_number': 9,
        'end_page_number': 3,
      })!;

      expect(citation.endPage, 9);
      expect(citation.spansPages, isFalse);
    });

    test('a missing end page means a single page', () {
      final AiCitation citation = AiCitation.fromJson(<String, dynamic>{
        'start_page_number': 5,
      })!;
      expect(citation.endPage, 5);
    });
  });

  group('AiMessage', () {
    test('appending grows the text and keeps it streaming', () {
      const AiMessage message = AiMessage(
        role: AiRole.assistant,
        text: 'The term ',
        isStreaming: true,
      );

      final AiMessage grown = message.appending('begins in April.');
      expect(grown.text, 'The term begins in April.');
      expect(grown.isStreaming, isTrue);
    });

    // A refusal is a decision and a failure is a malfunction. Conflating them
    // sends the user to retry something that will be declined again.
    test('a refusal is not a failure', () {
      const AiMessage refused = AiMessage(
        role: AiRole.assistant,
        text: '',
        refusalReason: 'Declined.',
      );

      expect(refused.wasRefused, isTrue);
      expect(refused.hasFailed, isFalse);
    });

    // Someone who watched two paragraphs arrive should not be left with an
    // empty bubble when the stream dies.
    test('a failed turn keeps the text it had already produced', () {
      const AiMessage partial = AiMessage(
        role: AiRole.assistant,
        text: 'Two paragraphs arrived',
        isStreaming: true,
      );

      final AiMessage failed = partial.copyWith(
        isStreaming: false,
        failure: const NetworkFailure(),
      );

      expect(failed.hasFailed, isTrue);
      expect(failed.text, 'Two paragraphs arrived');
    });

    test('a finished turn with no text is empty; a streaming one is not', () {
      const AiMessage streaming = AiMessage(
        role: AiRole.assistant,
        text: '',
        isStreaming: true,
      );
      const AiMessage finished = AiMessage(role: AiRole.assistant, text: '  ');

      expect(streaming.isEmpty, isFalse);
      expect(finished.isEmpty, isTrue);
    });
  });

  group('AiConversation', () {
    const AiMessage streamingReply = AiMessage(
      role: AiRole.assistant,
      text: '',
      isStreaming: true,
    );

    test('is busy while awaiting a reply and while one streams', () {
      expect(
        AiConversation.empty.copyWith(isAwaitingReply: true).isBusy,
        isTrue,
      );
      expect(AiConversation.empty.withAppended(streamingReply).isBusy, isTrue);
      expect(
        AiConversation.empty.withAppended(const AiMessage.user('hi')).isBusy,
        isFalse,
      );
    });

    // Every streamed chunk replaces the final message; getting this wrong
    // appends a new bubble per token.
    test('replacing the last message grows the thread in place', () {
      final AiConversation thread = AiConversation.empty
          .withAppended(const AiMessage.user('What is this?'))
          .withAppended(streamingReply);

      final AiConversation grown = thread.withLastReplaced(
        streamingReply.appending('A lease.'),
      );

      expect(grown.messages, hasLength(2));
      expect(grown.last!.text, 'A lease.');
      expect(grown.messages.first.text, 'What is this?');
    });

    test('replacing on an empty thread appends instead of throwing', () {
      final AiConversation thread = AiConversation.empty.withLastReplaced(
        streamingReply,
      );
      expect(thread.messages, hasLength(1));
    });

    test('clears a failure only when asked', () {
      const Failure failure = NetworkFailure();
      final AiConversation failed = AiConversation.empty.copyWith(
        failure: failure,
      );

      expect(failed.copyWith(isAwaitingReply: true).failure, failure);
      expect(failed.copyWith(clearFailure: true).failure, isNull);
    });
  });

  group('AiDocument', () {
    AiDocument documentOf(int characters) => AiDocument(
      handle: 'doc_1',
      contentHash: 'hash',
      fileName: 'Lease.pdf',
      pageCount: 20,
      characterCount: characters,
    );

    // A scan is a picture of words. Asking a model about one produces a
    // confident answer about nothing, so the screen must be able to tell.
    test('a document with almost no text is effectively empty', () {
      expect(documentOf(0).isEffectivelyEmpty, isTrue);
      expect(documentOf(50).isEffectivelyEmpty, isTrue);
      expect(documentOf(5000).isEffectivelyEmpty, isFalse);
    });

    test('an implausibly large document is caught before an upload', () {
      expect(documentOf(1000).isTooLarge, isFalse);
      expect(documentOf(AiDocument.maximumCharacters + 1).isTooLarge, isTrue);
    });

    test('a handle with no stated expiry is not treated as expired', () {
      expect(documentOf(5000).isExpired, isFalse);
    });

    test('a handle past its expiry is expired', () {
      final AiDocument stale = AiDocument(
        handle: 'doc_1',
        contentHash: 'hash',
        fileName: 'Lease.pdf',
        pageCount: 20,
        characterCount: 5000,
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(stale.isExpired, isTrue);
    });
  });
}
