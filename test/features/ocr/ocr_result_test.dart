import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/ocr/domain/ocr_result.dart';

OcrBlock block(
  String text, {
  int page = 0,
  double confidence = 0,
  Rect bounds = const Rect.fromLTWH(0, 0, 1, 0.05),
}) => OcrBlock(
  text: text,
  pageIndex: page,
  bounds: bounds,
  confidence: confidence,
);

OcrResult resultOf(List<OcrBlock> blocks, {int pageCount = 1}) => OcrResult(
  fileId: 1,
  sourceHash: 'hash',
  blocks: blocks,
  pageCount: pageCount,
  recognisedAt: DateTime(2026, 4, 1),
);

void main() {
  group('OcrScript', () {
    test('only Latin can be written with the standard PDF fonts', () {
      // The searchable-copy step warns on anything else, because Helvetica
      // cannot encode Devanagari or Hangul.
      expect(OcrScript.latin.hasStandardPdfFont, isTrue);
      for (final OcrScript script in OcrScript.values) {
        if (script == OcrScript.latin) continue;
        expect(
          script.hasStandardPdfFont,
          isFalse,
          reason: '${script.label} has no standard PDF font',
        );
      }
    });
  });

  group('OcrBlock', () {
    test('treats whitespace-only text as empty', () {
      expect(block('   ').isEmpty, isTrue);
      expect(block('hello').isEmpty, isFalse);
    });

    test('round-trips through its stored form', () {
      final OcrBlock original = block(
        'Invoice total',
        page: 3,
        confidence: 0.82,
        bounds: const Rect.fromLTWH(0.1, 0.2, 0.5, 0.04),
      );

      final OcrBlock restored = OcrBlock.fromEmbed(original.toEmbed());
      expect(restored.text, original.text);
      expect(restored.pageIndex, original.pageIndex);
      expect(restored.confidence, closeTo(original.confidence, 1e-9));
      expect(restored.bounds.left, closeTo(0.1, 1e-9));
      expect(restored.bounds.width, closeTo(0.5, 1e-9));
    });
  });

  group('OcrResult text', () {
    test('joins blocks in order, one line each', () {
      final OcrResult result = resultOf(<OcrBlock>[
        block('First line'),
        block('Second line'),
      ]);
      expect(result.fullText, 'First line\nSecond line');
    });

    test('skips empty blocks rather than emitting blank lines', () {
      final OcrResult result = resultOf(<OcrBlock>[
        block('Real'),
        block('   '),
        block('Also real'),
      ]);
      expect(result.fullText, 'Real\nAlso real');
    });

    test('counts words and characters', () {
      final OcrResult result = resultOf(<OcrBlock>[
        block('one two three'),
        block('four'),
      ]);
      expect(result.wordCount, 4);
      expect(result.characterCount, 'one two three\nfour'.length);
    });

    test('reports empty when nothing readable was found', () {
      expect(resultOf(<OcrBlock>[block(' '), block('')]).isEmpty, isTrue);
      expect(resultOf(<OcrBlock>[block('x')]).isEmpty, isFalse);
    });

    test('groups blocks by page', () {
      final OcrResult result = resultOf(<OcrBlock>[
        block('a', page: 0),
        block('b', page: 1),
        block('c', page: 0),
      ], pageCount: 2);

      expect(result.blocksOnPage(0).map((OcrBlock b) => b.text), <String>[
        'a',
        'c',
      ]);
      expect(result.blocksOnPage(1).map((OcrBlock b) => b.text), <String>['b']);
      expect(result.blocksOnPage(9), isEmpty);
    });
  });

  group('OcrResult confidence', () {
    test('averages only the blocks that reported a score', () {
      // ML Kit omits confidence on some scripts. Counting those as zero would
      // report every Chinese document as unreliable.
      final OcrResult result = resultOf(<OcrBlock>[
        block('a', confidence: 0.9),
        block('b', confidence: 0.7),
        block('c'),
      ]);
      expect(result.averageConfidence, closeTo(0.8, 1e-9));
    });

    test('is zero when nothing reported a score', () {
      expect(resultOf(<OcrBlock>[block('a')]).averageConfidence, 0);
    });

    test('warns only when a real score is genuinely low', () {
      expect(
        resultOf(<OcrBlock>[block('a', confidence: 0.4)]).isLowConfidence,
        isTrue,
      );
      expect(
        resultOf(<OcrBlock>[block('a', confidence: 0.9)]).isLowConfidence,
        isFalse,
      );
      // No score at all is not evidence of a bad result.
      expect(resultOf(<OcrBlock>[block('a')]).isLowConfidence, isFalse);
    });
  });

  group('OcrResult persistence', () {
    test('survives a round trip through its entity', () {
      final OcrResult original = resultOf(<OcrBlock>[
        block('Line one', confidence: 0.9),
        block('Line two', page: 1, confidence: 0.8),
      ], pageCount: 2);

      final OcrResult restored = OcrResult.fromEntity(original.toEntity());

      expect(restored.fileId, original.fileId);
      expect(restored.sourceHash, original.sourceHash);
      expect(restored.pageCount, original.pageCount);
      expect(restored.fullText, original.fullText);
      expect(restored.blocks.length, 2);
      expect(restored.isEmbeddedInPdf, isFalse);
    });

    test('the stored entity carries the derived full text and confidence', () {
      final OcrResult result = resultOf(<OcrBlock>[
        block('Hello', confidence: 0.6),
      ]);
      expect(result.toEntity().fullText, 'Hello');
      expect(result.toEntity().averageConfidence, closeTo(0.6, 1e-9));
    });

    test('markEmbedded is reflected by copyWith', () {
      final OcrResult result = resultOf(<OcrBlock>[block('x')]);
      expect(result.copyWith(isEmbeddedInPdf: true).isEmbeddedInPdf, isTrue);
      // Everything else is carried over untouched.
      expect(result.copyWith(isEmbeddedInPdf: true).blocks, result.blocks);
    });
  });
}
