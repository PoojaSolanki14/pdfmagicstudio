import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/data/pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

@immutable
class ExtractTextRequest {
  const ExtractTextRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.preserveLayout,
    required this.markPageBreaks,
    this.password,
  });

  final String sourcePath;

  /// A `.txt` file. The extension is decided by the repository, not here.
  final String outputPath;

  final bool preserveLayout;
  final bool markPageBreaks;
  final String? password;
}

/// What an extraction found, beyond the file it wrote.
///
/// [EngineOutcome] has nowhere to put "the document had no text in it", and that
/// is the single most important thing this job can discover: it is the difference
/// between a working tool and a broken one, from the user's point of view. So the
/// counts come back on their own type and the repository turns them into a note.
@immutable
class TextExtractionOutcome {
  const TextExtractionOutcome({
    required this.engine,
    this.pagesWithText = 0,
    this.pageCount = 0,
    this.characterCount = 0,
  });

  const TextExtractionOutcome.failed(this.engine)
    : pagesWithText = 0,
      pageCount = 0,
      characterCount = 0;

  final EngineOutcome engine;

  /// Pages that yielded at least one non-whitespace character.
  final int pagesWithText;

  final int pageCount;
  final int characterCount;

  /// True when the document is almost certainly a scan: it has pages, and none
  /// of them contain text a parser can read.
  bool get isProbablyScanned => pageCount > 0 && pagesWithText == 0;

  /// True when some pages had text and others did not — a document with scanned
  /// inserts, which is common and worth saying out loud.
  bool get isPartiallyScanned => pagesWithText > 0 && pagesWithText < pageCount;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Writes the text a document *contains* to a UTF-8 text file.
///
/// **The limit worth stating plainly:** this reads the text objects in the PDF.
/// It does not look at pixels. A scanned page contains a picture of words and no
/// words, so it produces nothing here however legible it is to a human — that is
/// what the OCR tool is for, and the outcome carries the counts that let the
/// screen say so rather than handing back an empty file.
///
/// Written page by page rather than in one `extractText()` call over the whole
/// document, for two reasons: progress can be reported on a 400-page report
/// instead of the bar sitting still for a minute, and a single page whose content
/// stream is malformed is skipped instead of taking the other 399 with it.
TextExtractionOutcome runExtractTextJob(IsolateJob<ExtractTextRequest> job) {
  final ExtractTextRequest request = job.argument;
  final File source = File(request.sourcePath);

  if (!source.existsSync()) {
    return const TextExtractionOutcome.failed(
      EngineOutcome.failure(EngineError.sourceMissing),
    );
  }

  PdfDocument? document;
  RandomAccessFile? handle;

  try {
    document = openPdf(source, request.password);
    final int pageCount = document.pages.count;
    if (pageCount == 0) {
      return const TextExtractionOutcome.failed(
        EngineOutcome.failure(EngineError.emptyResult),
      );
    }

    final PdfTextExtractor extractor = PdfTextExtractor(document);
    final File target = File(request.outputPath);
    target.parent.createSync(recursive: true);

    // Streamed rather than accumulated. The text of a large document is tens of
    // megabytes of Dart string, and building it whole before writing a byte
    // doubles the peak for no benefit.
    //
    // A `RandomAccessFile` rather than an `IOSink` because this entry point is
    // synchronous, as every engine entry point in the app is. `IOSink.close()`
    // returns a future, so returning without awaiting it would let the outcome
    // reach the repository — which decides success by looking for the file —
    // while the last pages were still sitting in a buffer.
    handle = target.openSync(mode: FileMode.write);

    int pagesWithText = 0;
    int characters = 0;

    for (int index = 0; index < pageCount; index++) {
      job.report(
        JobProgress(
          fraction: index / pageCount,
          label: 'Reading page ${index + 1} of $pageCount',
          step: index + 1,
          total: pageCount,
        ),
      );

      final String pageText = _textOfPage(
        extractor,
        index,
        preserveLayout: request.preserveLayout,
      );

      if (pageText.trim().isNotEmpty) {
        pagesWithText++;
        characters += pageText.length;
      }

      final StringBuffer chunk = StringBuffer();
      if (request.markPageBreaks) {
        if (index > 0) chunk.write('\n\n');
        chunk.write('--- Page ${index + 1} ---\n');
      } else if (index > 0) {
        chunk.write('\n\n');
      }
      chunk.write(normaliseExtractedText(pageText));

      handle.writeFromSync(utf8.encode(chunk.toString()));
    }

    handle
      ..writeFromSync(utf8.encode('\n'))
      ..closeSync();
    handle = null;

    return TextExtractionOutcome(
      engine: EngineOutcome.success(
        outputPaths: <String>[request.outputPath],
        pageCount: pageCount,
      ),
      pagesWithText: pagesWithText,
      pageCount: pageCount,
      characterCount: characters,
    );
  } on PdfEngineException catch (e) {
    return TextExtractionOutcome.failed(
      EngineOutcome.failure(e.error, detail: request.sourcePath),
    );
  } catch (error) {
    return TextExtractionOutcome.failed(
      EngineOutcome.failure(classifyPdfError(error), detail: error.toString()),
    );
  } finally {
    // Only reached on the failure paths — the success path closes and nulls the
    // handle above so the file is on disk before the outcome is returned.
    try {
      handle?.closeSync();
    } catch (_) {
      // Closing a handle we are already abandoning is not worth a second
      // failure on top of the one that brought us here.
    }
    document?.dispose();
  }
}

/// One page's text, or an empty string where the page will not parse.
///
/// A malformed content stream throws out of the extractor. Swallowing it per
/// page is what keeps one bad page from costing the whole document — the same
/// trade repair makes, and for the same reason.
String _textOfPage(
  PdfTextExtractor extractor,
  int index, {
  required bool preserveLayout,
}) {
  try {
    return extractor.extractText(
      startPageIndex: index,
      endPageIndex: index,
      layoutText: preserveLayout,
    );
  } catch (_) {
    return '';
  }
}

/// Tidies extracted text without changing what it says.
///
/// Three things, all of which are artefacts of extraction rather than content:
/// carriage returns from documents written on Windows, form feeds the extractor
/// emits at page boundaries we already mark ourselves, and trailing spaces left
/// by layout padding. Blank lines are *kept* — in extracted text they are usually
/// the only surviving paragraph boundary.
///
/// Public so it can be tested directly. It is pure string work with several
/// fencepost cases, which should not only be exercised through a PDF parser.
String normaliseExtractedText(String raw) {
  if (raw.isEmpty) return '';

  final String unified = raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\f', '');

  return unified
      .split('\n')
      .map((String line) => line.replaceFirst(RegExp(r'[ \t]+$'), ''))
      .join('\n')
      .trimRight();
}
