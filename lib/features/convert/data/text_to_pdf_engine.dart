import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/data/pdf_engine.dart';
import '../domain/conversion.dart';
import 'text_markup.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

@immutable
class TextToPdfRequest {
  const TextToPdfRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.formatIndex,
    required this.fontSize,
    required this.marginPoints,
    required this.isMonospaced,
  });

  final String sourcePath;
  final String outputPath;

  /// [TextSourceFormat] as its index. An enum sends cleanly across a port, but
  /// keeping the wire format primitive is the rule the whole engine layer holds
  /// to, and an index costs nothing to resolve on the far side.
  final int formatIndex;

  final double fontSize;
  final double marginPoints;
  final bool isMonospaced;

  TextSourceFormat get format => TextSourceFormat.values[formatIndex];
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// A4 in points.
const Size _a4 = Size(595, 842);

/// Typesets a text file as a paginated PDF.
///
/// Three formats arrive here and one thing leaves: flowing body text on A4.
/// Markup is reduced to its words by `text_markup.dart`, which explains at
/// length why rendering HTML or RTF faithfully is not something a PDF library
/// can honestly claim to do.
///
/// Pagination is Syncfusion's rather than hand-rolled. [PdfTextElement] with
/// [PdfLayoutType.paginate] measures the text against the page box and adds
/// pages until it runs out, which is the same measurement the draw uses — a
/// hand-written line breaker would be a second implementation of font metrics
/// and would disagree with the renderer on exactly the long words where it
/// matters.
///
/// Blank lines are converted to a space-bearing line rather than left empty,
/// because an empty string contributes no height and paragraph breaks would
/// vanish.
EngineOutcome runTextToPdfJob(IsolateJob<TextToPdfRequest> job) {
  final TextToPdfRequest request = job.argument;
  final File source = File(request.sourcePath);

  if (!source.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  job.report(const JobProgress(fraction: 0.1, label: 'Reading the file'));

  final String raw;
  try {
    raw = decodeTextBytes(source.readAsBytesSync());
  } catch (_) {
    return const EngineOutcome.failure(EngineError.corruptDocument);
  }

  job.report(const JobProgress(fraction: 0.3, label: 'Preparing the text'));

  final String body = switch (request.format) {
    TextSourceFormat.plain => raw,
    TextSourceFormat.html => htmlToPlainText(raw),
    TextSourceFormat.rtf => rtfToPlainText(raw),
  };

  final String typesettable = prepareForTypesetting(body);
  if (typesettable.trim().isEmpty) {
    // Not a corrupt file and not a write failure — there is simply nothing in it
    // to set. `emptyResult` is the code whose message says exactly that.
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  final PdfDocument output = PdfDocument();
  try {
    clearPageMargins(output);
    output.pageSettings.size = _a4;

    final double margin = request.marginPoints.clamp(0.0, 200.0);
    final Rect textBox = Rect.fromLTWH(
      margin,
      margin,
      (_a4.width - margin * 2).clamp(24.0, _a4.width),
      (_a4.height - margin * 2).clamp(24.0, _a4.height),
    );

    job.report(
      const JobProgress(fraction: 0.55, label: 'Laying out the pages'),
    );

    final PdfTextElement element = PdfTextElement(
      text: typesettable,
      font: PdfStandardFont(
        request.isMonospaced ? PdfFontFamily.courier : PdfFontFamily.helvetica,
        request.fontSize.clamp(6.0, 32.0),
      ),
      brush: PdfSolidBrush(PdfColor(17, 17, 17)),
    );

    // `paginateBounds` has to be set as well as `bounds`: the first is the box
    // used on every page the layout adds, and without it continuation pages are
    // laid out against the full page and lose the margin.
    final PdfLayoutResult? result = element.draw(
      page: output.pages.add(),
      bounds: textBox,
      format: PdfLayoutFormat(
        layoutType: PdfLayoutType.paginate,
        breakType: PdfLayoutBreakType.fitPage,
        paginateBounds: textBox,
      ),
    );

    if (result == null || output.pages.count == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    job.report(
      const JobProgress(fraction: 0.85, label: 'Writing the document'),
    );

    return writeBuiltPdf(
      output,
      request.outputPath,
      pageCount: output.pages.count,
    );
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    output.dispose();
  }
}

/// Decodes text bytes, preferring UTF-8 and falling back to Latin-1.
///
/// There is no reliable way to detect an eight-bit encoding, so the choice is
/// between guessing and refusing. UTF-8 is self-validating — arbitrary bytes are
/// very unlikely to form a valid sequence — so trying it first and falling back
/// gets the answer right on both a modern file and a Windows-1252 one from 2003.
/// A BOM, if present, is stripped: it is an encoding marker, not a character, and
/// left in place it renders as a stray glyph at the top of page one.
///
/// Public so it can be tested against real byte sequences rather than only
/// through a file.
String decodeTextBytes(Uint8List bytes) {
  if (bytes.isEmpty) return '';

  // UTF-8 BOM.
  Uint8List body = bytes;
  if (body.length >= 3 &&
      body[0] == 0xEF &&
      body[1] == 0xBB &&
      body[2] == 0xBF) {
    body = Uint8List.sublistView(body, 3);
  }

  try {
    return utf8.decode(body);
  } on FormatException {
    return latin1.decode(body, allowInvalid: true);
  }
}

/// Normalises text so the layout engine measures it the way a reader reads it.
///
/// Four things:
///
///  * line endings unified, so a Windows file does not gain a blank line
///    between every pair of lines;
///  * tabs expanded to four spaces, because [PdfTextElement] does not implement
///    tab stops and an un-expanded tab collapses to nothing;
///  * blank lines given a single space, since a zero-width line contributes no
///    height and every paragraph break would otherwise disappear;
///  * runs of three or more blank lines collapsed to one, which is what the
///    author meant by any of them.
///
/// Public for the same reason as the strippers: it is pure string work with
/// fencepost cases, and testing it through a PDF writer would prove very little.
String prepareForTypesetting(String input) {
  if (input.isEmpty) return '';

  final String unified = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .replaceAll('\t', '    ');

  return unified
      .split('\n')
      .map((String line) => line.trim().isEmpty ? ' ' : line)
      .join('\n');
}
