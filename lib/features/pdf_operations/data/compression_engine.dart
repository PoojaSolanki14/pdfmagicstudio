import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

/// One page already re-encoded, waiting to be written back into a document.
@immutable
class EncodedPage {
  const EncodedPage({required this.pageIndex, required this.imagePath});

  final int pageIndex;

  /// A JPEG produced on the platform side by `PageCompressor`.
  final String imagePath;
}

/// Shrink a document, by one of two quite different mechanisms.
///
/// Which one runs is decided by whether [pages] is empty, not by a flag: the
/// lossy path *is* the presence of re-encoded pages, and a request that claimed
/// to be lossy with nothing to draw would be a state the engine has to check
/// for. Making it unrepresentable is cheaper than validating it.
@immutable
class CompressRequest {
  const CompressRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.pages,
    required this.stripMetadata,
    this.password,
  });

  final String sourcePath;
  final String outputPath;

  /// Empty for the lossless path, which rewrites the file's structure and
  /// leaves every page alone. Otherwise one entry per page, in page order.
  final List<EncodedPage> pages;

  final bool stripMetadata;

  final String? password;

  bool get isLossy => pages.isNotEmpty;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Makes a document smaller, and refuses to write it if it did not.
///
/// **The lossless path** re-serialises the document with three settings
/// changed, and every byte it saves comes from structure rather than content:
///
///  * `incrementalUpdate = false` drops every earlier revision. Syncfusion's
///    default is to append changes to the end of the file and leave the
///    original bytes at the front, so a form that has been filled and saved a
///    dozen times carries twelve copies of itself. This is where the large
///    lossless wins come from.
///  * `crossReferenceStream` replaces the plain-text cross-reference table with
///    a compressed stream, and lets objects be packed into object streams.
///  * `compressionLevel = best` asks the Flate encoder to work harder on
///    everything written out.
///
/// None of that touches a page, so text stays selectable, links stay live and
/// annotations survive. It also means a document whose content is already
/// compressed — most PDFs produced this decade — may barely move.
///
/// **The lossy path** does not compress the pages at all: it replaces them.
/// Each page arrives as a JPEG rendered from the original, and the output is a
/// new document built from those images at the original page sizes. That is
/// what actually takes a 40 MB scan to 3 MB, and it costs the document every
/// piece of selectable text, every annotation, every link and its outline. The
/// screen says so before the user picks a level, not after.
///
/// **Nothing is written unless it is smaller.** Both paths can produce a file
/// larger than the one they started from — the lossless one on a document that
/// was already optimally packed, the lossy one on pages of plain text, where a
/// photograph of a paragraph is bigger than the paragraph. Keeping that output
/// would leave the user worse off in both size and fidelity, so the file is
/// deleted and the job reports [EngineError.nothingGained] instead.
EngineOutcome runCompressJob(IsolateJob<CompressRequest> job) {
  final CompressRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  final int sourceBytes = file.lengthSync();

  final EngineOutcome outcome = request.isLossy
      ? _rebuildFromImages(job, request)
      : _restructure(job, request);

  if (outcome.isFailure) return outcome;

  return _keepOnlyIfSmaller(outcome, sourceBytes: sourceBytes);
}

/// The lossless path: same pages, tighter file.
EngineOutcome _restructure(
  IsolateJob<CompressRequest> job,
  CompressRequest request,
) {
  PdfDocument? document;
  try {
    job.report(const JobProgress(fraction: 0.15, label: 'Opening document'));
    document = openPdf(File(request.sourcePath), request.password);

    final int pageCount = document.pages.count;
    if (pageCount == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    job.report(
      const JobProgress(fraction: 0.45, label: 'Rebuilding file structure'),
    );

    document
      ..compressionLevel = PdfCompressionLevel.best
      ..fileStructure.incrementalUpdate = false
      ..fileStructure.crossReferenceType =
          PdfCrossReferenceType.crossReferenceStream;

    if (request.stripMetadata) _stripMetadata(document);

    job.report(const JobProgress(fraction: 0.8, label: 'Saving'));
    return writeLoadedPdf(document, request.outputPath, pageCount: pageCount);
  } on PdfEngineException catch (e) {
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

/// The lossy path: every page replaced by a picture of itself.
///
/// The source is opened even though none of its content is used, because the
/// page *sizes* are needed and they are the one thing a JPEG cannot tell us.
/// Rebuilding an A4 page as Letter because the render happened to be 1240 px
/// wide would be a subtle, permanent defect in every compressed document.
EngineOutcome _rebuildFromImages(
  IsolateJob<CompressRequest> job,
  CompressRequest request,
) {
  PdfDocument? source;
  final PdfDocument output = PdfDocument();

  try {
    source = openPdf(File(request.sourcePath), request.password);
    clearPageMargins(output);

    final int total = source.pages.count;
    if (total == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    final Map<int, String> byIndex = <int, String>{
      for (final EncodedPage page in request.pages)
        page.pageIndex: page.imagePath,
    };

    for (int i = 0; i < total; i++) {
      // The render was the first 70% of the bar; assembling is the rest.
      job.report(
        JobProgress(
          fraction: 0.7 + (i / total) * 0.25,
          label: 'Rebuilding page ${i + 1} of $total',
          step: i + 1,
          total: total,
        ),
      );

      final String? imagePath = byIndex[i];
      if (imagePath == null) {
        return EngineOutcome.failure(
          EngineError.corruptDocument,
          detail: 'Page ${i + 1} was not rendered',
        );
      }

      final File image = File(imagePath);
      if (!image.existsSync()) {
        return EngineOutcome.failure(
          EngineError.corruptDocument,
          detail: 'Render of page ${i + 1} is missing',
        );
      }

      final PdfPage page = source.pages[i];
      addFullBleedPage(
        output,
        image.readAsBytesSync(),
        displaySizeOf(page.size, page.rotation),
      );
    }

    output
      ..compressionLevel = PdfCompressionLevel.best
      ..fileStructure.crossReferenceType =
          PdfCrossReferenceType.crossReferenceStream;

    if (request.stripMetadata) {
      _stripMetadata(output);
    } else {
      _copyMetadata(from: source, to: output);
    }

    job.report(const JobProgress(fraction: 0.95, label: 'Saving'));
    return writeBuiltPdf(output, request.outputPath, pageCount: total);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    source?.dispose();
    output.dispose();
  }
}

/// Deletes output that came out no smaller than the input.
///
/// The one-percent threshold is not a rounding convenience. Below it the user
/// has traded a rebuild — and on the lossy path, every word of selectable text
/// — for a saving they cannot see in a file listing. Telling them there was
/// nothing to gain is a better outcome than handing them that file.
EngineOutcome _keepOnlyIfSmaller(
  EngineOutcome outcome, {
  required int sourceBytes,
}) {
  if (outcome.outputPaths.isEmpty || sourceBytes <= 0) return outcome;

  final File written = File(outcome.outputPaths.first);
  if (!written.existsSync()) return outcome;

  final int outputBytes = written.lengthSync();
  if (outputBytes < sourceBytes * 0.99) return outcome;

  try {
    written.deleteSync();
  } catch (_) {
    // A leftover file is a smaller problem than reporting the wrong outcome.
  }

  return EngineOutcome.failure(
    EngineError.nothingGained,
    detail: '$sourceBytes bytes in, $outputBytes bytes out',
  );
}

/// Carries the document's own description onto a rebuilt copy.
///
/// The lossy path builds a new document, which starts with no properties at
/// all. Losing the title and author of every compressed file would be a quiet
/// second cost on top of the one the user agreed to.
void _copyMetadata({required PdfDocument from, required PdfDocument to}) {
  try {
    final PdfDocumentInformation source = from.documentInformation;
    to.documentInformation
      ..title = source.title
      ..author = source.author
      ..subject = source.subject
      ..keywords = source.keywords;
  } catch (_) {
    // A document whose information dictionary will not read is not a reason to
    // fail a compression that has otherwise worked.
  }
}

void _stripMetadata(PdfDocument document) {
  document.documentInformation
    ..title = ''
    ..author = ''
    ..subject = ''
    ..keywords = '';
}
