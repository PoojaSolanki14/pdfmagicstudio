import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/data/repair_engine.dart';

/// A stand-in for a document's bytes. The content between the markers is never
/// parsed by [salvagePdfExtent] — it only finds the boundaries.
Uint8List bytesOf(String text) => Uint8List.fromList(utf8.encode(text));

String textOf(Uint8List? bytes) =>
    bytes == null ? '' : utf8.decode(bytes, allowMalformed: true);

void main() {
  group('salvagePdfExtent', () {
    test('leaves a well-formed file alone', () {
      // Nothing around the document means re-parsing the same bytes would ask
      // the parser a question it has already answered.
      final Uint8List clean = bytesOf('%PDF-1.7\nbody\n%%EOF');
      expect(salvagePdfExtent(clean), isNull);
    });

    test('drops rubbish in front of the header', () {
      // The common shape of this: an HTTP error page or a proxy notice saved
      // to disk with a .pdf name, followed by the real document.
      final Uint8List junked = bytesOf(
        '<html>Service unavailable</html>\n%PDF-1.4\nbody\n%%EOF',
      );
      expect(textOf(salvagePdfExtent(junked)), '%PDF-1.4\nbody\n%%EOF');
    });

    test('drops bytes appended after the last marker', () {
      final Uint8List trailing = bytesOf(
        '%PDF-1.7\nbody\n%%EOF\x00\x00garbage from a bad transfer',
      );
      expect(textOf(salvagePdfExtent(trailing)), '%PDF-1.7\nbody\n%%EOF');
    });

    test('keeps every revision, trimming only past the last marker', () {
      // An incrementally-updated document has an %%EOF per revision. Cutting at
      // the first would silently roll the document back to how it looked
      // several saves ago — a far worse outcome than refusing to repair it.
      final Uint8List updated = bytesOf(
        '%PDF-1.7\nfirst\n%%EOF\nsecond revision\n%%EOF\ntrailing junk',
      );
      expect(
        textOf(salvagePdfExtent(updated)),
        '%PDF-1.7\nfirst\n%%EOF\nsecond revision\n%%EOF',
      );
    });

    test('salvages a header-only file with no end marker', () {
      // A truncated download. Everything from the header onwards is all there
      // is, and the parser is the one entitled to decide whether it is enough.
      final Uint8List truncated = bytesOf('leading\n%PDF-1.7\nbody but no end');
      expect(textOf(salvagePdfExtent(truncated)), '%PDF-1.7\nbody but no end');
    });

    test('gives up on a file with no header at all', () {
      expect(salvagePdfExtent(bytesOf('this was never a PDF')), isNull);
    });

    test('gives up rather than returning an empty range', () {
      // A file whose only %%EOF sits before its %PDF- marker: two fragments of
      // different documents, not one recoverable document.
      expect(salvagePdfExtent(bytesOf('%%EOF junk %PDF-1.7')), isNull);
    });

    test('handles a file shorter than the markers it looks for', () {
      expect(salvagePdfExtent(bytesOf('%P')), isNull);
      expect(salvagePdfExtent(Uint8List(0)), isNull);
    });
  });
}
