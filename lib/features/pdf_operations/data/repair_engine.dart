import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

@immutable
class RepairRequest {
  const RepairRequest({
    required this.sourcePath,
    required this.outputPath,
    this.password,
  });

  final String sourcePath;
  final String outputPath;
  final String? password;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Rebuilds a document that a reader will not open, as far as it can be
/// rebuilt.
///
/// **What "repair" honestly means here.** There is no general recovery of a PDF
/// whose object graph is gone — if the bytes describing a page have been
/// overwritten, no tool on any platform can invent them back. What this does is
/// handle the three kinds of damage that are both common and genuinely fixable,
/// in order of how cheap they are to try:
///
///  1. **A broken index over intact content.** A cross-reference table whose
///     offsets no longer match, or a chain of incremental updates with a
///     corrupt tail. The parser is lenient enough to find its way through; the
///     fix is to save the result as a single clean revision, so what comes out
///     has one index and that index is correct.
///  2. **Rubbish around the document.** A file that starts with an HTTP header
///     or an error page, or ends with bytes appended after `%%EOF` by a
///     transfer that went wrong. Neither damages the PDF — they just stop it
///     being recognised as one. Trimming to the real boundaries recovers the
///     whole document intact.
///  3. **A few unreadable pages in an otherwise sound document.** The straight
///     rewrite fails on the first bad page, so the fallback copies pages one at
///     a time and leaves out the ones that throw. That loses pages, so it is
///     the last thing tried rather than the first, and the count of what was
///     dropped is reported rather than buried — a user who gets 38 of 40 pages
///     back needs to know which document they are now holding.
///
/// Anything past that fails, and says so. A "repaired" file that silently lost
/// half its content would be worse than an honest refusal.
EngineOutcome runRepairJob(IsolateJob<RepairRequest> job) {
  final RepairRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  final Uint8List original;
  try {
    original = file.readAsBytesSync();
  } catch (_) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }
  if (original.isEmpty) {
    return const EngineOutcome.failure(EngineError.corruptDocument);
  }

  job.report(const JobProgress(fraction: 0.15, label: 'Reading the file'));

  PdfDocument? document;
  try {
    document = _openHowever(job, original, request.password);
    if (document == null) {
      return const EngineOutcome.failure(EngineError.corruptDocument);
    }

    final int pageCount = document.pages.count;
    if (pageCount == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    job.report(
      JobProgress(
        fraction: 0.6,
        label: 'Rewriting $pageCount ${pageCount == 1 ? 'page' : 'pages'}',
      ),
    );

    // A clean, single-revision rewrite. This is the repair in the common case:
    // whatever index the file arrived with is discarded and a correct one is
    // written from the parsed document.
    document
      ..compressionLevel = PdfCompressionLevel.best
      ..fileStructure.incrementalUpdate = false
      ..fileStructure.crossReferenceType =
          PdfCrossReferenceType.crossReferenceStream;

    final EngineOutcome rewritten = writeLoadedPdf(
      document,
      request.outputPath,
      pageCount: pageCount,
    );
    if (!rewritten.isFailure) return rewritten;

    job.report(
      const JobProgress(fraction: 0.75, label: 'Salvaging page by page'),
    );
    return _rebuildPageByPage(job, document, request.outputPath);
  } on PdfEngineException catch (e) {
    // A password the user has not supplied is not damage, and telling someone
    // their locked document is broken would send them looking for a problem
    // that is not there.
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    document?.dispose();
  }
}

/// Opens the document by whichever route works, trying the cheapest first.
///
/// Rethrows [PdfEngineException] for a password problem — that is a different
/// answer from "damaged" and the caller reports it differently. Returns null
/// only when neither the file as it stands nor its salvaged extent will parse.
PdfDocument? _openHowever(
  IsolateJob<RepairRequest> job,
  Uint8List bytes,
  String? password,
) {
  try {
    return openPdfBytes(bytes, password);
  } on PdfEngineException catch (e) {
    if (e.error == EngineError.passwordRequired) rethrow;
  }

  final Uint8List? salvaged = salvagePdfExtent(bytes);
  if (salvaged == null) return null;

  job.report(
    const JobProgress(
      fraction: 0.35,
      label: 'Trimming what is not part of the document',
    ),
  );

  try {
    return openPdfBytes(salvaged, password);
  } on PdfEngineException catch (e) {
    if (e.error == EngineError.passwordRequired) rethrow;
    return null;
  }
}

/// Copies pages one at a time, leaving out the ones that will not copy.
///
/// Reached only when the straight rewrite has already failed, so the choice is
/// between a document missing some pages and no document at all. It reports how
/// many it dropped so the screen can say which of those two the user got.
EngineOutcome _rebuildPageByPage(
  IsolateJob<RepairRequest> job,
  PdfDocument source,
  String outputPath,
) {
  final PdfDocument output = PdfDocument();
  try {
    clearPageMargins(output);

    final int total = source.pages.count;
    int copied = 0;

    for (int i = 0; i < total; i++) {
      job.report(
        JobProgress(
          fraction: 0.75 + (i / total) * 0.2,
          label: 'Recovering page ${i + 1} of $total',
          step: i + 1,
          total: total,
        ),
      );

      try {
        copyPageInto(output, source.pages[i]);
        copied++;
      } catch (_) {
        // This page is the damage. Everything else is still worth having.
      }
    }

    if (copied == 0) {
      return const EngineOutcome.failure(EngineError.corruptDocument);
    }

    return writeBuiltPdf(
      output,
      outputPath,
      pageCount: copied,
      skippedPages: total - copied,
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

/// Returns [bytes] trimmed to the document's real boundaries, or null when
/// there is nothing to trim.
///
/// A PDF begins at `%PDF-` and ends at the last `%%EOF`. Files arrive with an
/// HTML error page in front of them, or with junk appended by a download that
/// resumed badly, and a parser that insists on the header being at offset zero
/// rejects a document that is completely intact three hundred bytes in.
///
/// Public so the behaviour can be tested directly — it is pure byte arithmetic
/// with several fencepost cases, which is exactly the kind of code that should
/// not only be exercised through a PDF parser.
Uint8List? salvagePdfExtent(Uint8List bytes) {
  final int start = _indexOf(bytes, _header, from: 0);
  if (start < 0) return null;

  final int eof = _lastIndexOf(bytes, _trailer);
  final int end = eof < 0 ? bytes.length : eof + _trailer.length;
  if (end <= start) return null;

  // Nothing around the document means nothing to gain by re-parsing the same
  // bytes; the caller has already tried them.
  if (start == 0 && end == bytes.length) return null;

  return Uint8List.sublistView(bytes, start, end);
}

/// `%PDF-`
const List<int> _header = <int>[0x25, 0x50, 0x44, 0x46, 0x2D];

/// `%%EOF`
const List<int> _trailer = <int>[0x25, 0x25, 0x45, 0x4F, 0x46];

int _indexOf(Uint8List haystack, List<int> needle, {required int from}) {
  final int limit = haystack.length - needle.length;
  for (int i = from; i <= limit; i++) {
    bool matched = true;
    for (int j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        matched = false;
        break;
      }
    }
    if (matched) return i;
  }
  return -1;
}

int _lastIndexOf(Uint8List haystack, List<int> needle) {
  for (int i = haystack.length - needle.length; i >= 0; i--) {
    bool matched = true;
    for (int j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        matched = false;
        break;
      }
    }
    if (matched) return i;
  }
  return -1;
}
