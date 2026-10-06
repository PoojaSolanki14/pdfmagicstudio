import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/convert/data/text_extraction_engine.dart';
import 'package:pdf_magic_studio/features/convert/data/text_to_pdf_engine.dart';
import 'package:pdf_magic_studio/features/pdf_operations/data/pdf_engine.dart';

/// A successful engine outcome, since these cases are about the counts beside it
/// rather than about the file it wrote.
const EngineOutcome _ok = EngineOutcome.success(
  outputPaths: <String>['/tmp/out.txt'],
);

void main() {
  group('decodeTextBytes', () {
    test('reads UTF-8', () {
      expect(
        decodeTextBytes(Uint8List.fromList(utf8.encode('café — naïve'))),
        'café — naïve',
      );
    });

    // A BOM is an encoding marker, not a character. Left in place it renders as a
    // stray glyph at the top of page one.
    test('strips a UTF-8 byte-order mark', () {
      final Uint8List withBom = Uint8List.fromList(<int>[
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('Hello'),
      ]);
      expect(decodeTextBytes(withBom), 'Hello');
    });

    // There is no reliable way to detect an eight-bit encoding, so the choice is
    // between guessing and refusing. UTF-8 is self-validating, so trying it first
    // gets both a modern file and a Windows-1252 one from 2003 right.
    test('falls back to Latin-1 for bytes that are not valid UTF-8', () {
      // 0xE9 alone is é in Latin-1 and an invalid UTF-8 sequence.
      final Uint8List latin = Uint8List.fromList(<int>[0x63, 0x61, 0x66, 0xE9]);
      expect(decodeTextBytes(latin), 'café');
    });

    test('an empty file decodes to an empty string', () {
      expect(decodeTextBytes(Uint8List(0)), '');
    });

    test('a file that is only a BOM decodes to an empty string', () {
      expect(decodeTextBytes(Uint8List.fromList(<int>[0xEF, 0xBB, 0xBF])), '');
    });
  });

  group('prepareForTypesetting', () {
    test('unifies line endings so a Windows file gains no blank lines', () {
      expect(prepareForTypesetting('a\r\nb'), 'a\nb');
      expect(prepareForTypesetting('a\rb'), 'a\nb');
    });

    // `PdfTextElement` does not implement tab stops, so an un-expanded tab
    // collapses to nothing and columns disappear.
    test('expands tabs to spaces', () {
      expect(prepareForTypesetting('a\tb'), 'a    b');
    });

    // A zero-width line contributes no height, so every paragraph break would
    // vanish from the laid-out page.
    test('gives blank lines a space so they keep their height', () {
      expect(prepareForTypesetting('one\n\ntwo'), 'one\n \ntwo');
    });

    test('collapses runs of blank lines to a single paragraph break', () {
      expect(prepareForTypesetting('one\n\n\n\n\ntwo'), 'one\n \ntwo');
    });

    test('a line of only whitespace is treated as blank', () {
      expect(prepareForTypesetting('one\n   \ntwo'), 'one\n \ntwo');
    });

    test('an empty input stays empty', () {
      expect(prepareForTypesetting(''), '');
    });

    test('a single line is untouched', () {
      expect(prepareForTypesetting('just one line'), 'just one line');
    });
  });

  group('normaliseExtractedText', () {
    test('unifies line endings', () {
      expect(normaliseExtractedText('a\r\nb'), 'a\nb');
      expect(normaliseExtractedText('a\rb'), 'a\nb');
    });

    // The extractor emits a form feed at page boundaries, which this file already
    // marks itself with a `--- Page n ---` rule.
    test('removes form feeds', () {
      expect(normaliseExtractedText('a\fb'), 'ab');
    });

    test('trims the trailing spaces that layout padding leaves', () {
      expect(normaliseExtractedText('a   \nb\t\t\nc'), 'a\nb\nc');
    });

    // Blank lines are usually the only surviving paragraph boundary in extracted
    // text, so collapsing them would lose real structure.
    test('keeps interior blank lines', () {
      expect(normaliseExtractedText('one\n\ntwo'), 'one\n\ntwo');
    });

    test('trims trailing whitespace but not leading indentation', () {
      expect(normaliseExtractedText('  indented\n\n\n'), '  indented');
    });

    test('an empty page yields an empty string', () {
      expect(normaliseExtractedText(''), '');
      expect(normaliseExtractedText('   \n  \n'), '');
    });
  });

  group('TextExtractionOutcome', () {
    // This is the classification that decides whether the user is told to run
    // OCR, and it is the difference between the tool looking broken and looking
    // honest.
    test('a document with pages and no text reads as scanned', () {
      const TextExtractionOutcome outcome = TextExtractionOutcome(
        engine: _ok,
        pageCount: 10,
      );
      expect(outcome.isProbablyScanned, isTrue);
      expect(outcome.isPartiallyScanned, isFalse);
    });

    test('a document with text on some pages reads as partially scanned', () {
      const TextExtractionOutcome outcome = TextExtractionOutcome(
        engine: _ok,
        pageCount: 10,
        pagesWithText: 7,
      );
      expect(outcome.isProbablyScanned, isFalse);
      expect(outcome.isPartiallyScanned, isTrue);
    });

    test('a fully textual document triggers neither notice', () {
      const TextExtractionOutcome outcome = TextExtractionOutcome(
        engine: _ok,
        pageCount: 10,
        pagesWithText: 10,
      );
      expect(outcome.isProbablyScanned, isFalse);
      expect(outcome.isPartiallyScanned, isFalse);
    });

    test('an empty document claims neither', () {
      const TextExtractionOutcome outcome = TextExtractionOutcome(engine: _ok);
      expect(outcome.isProbablyScanned, isFalse);
      expect(outcome.isPartiallyScanned, isFalse);
    });
  });
}
