import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------

/// One page to rebuild from pixels, and what to black out of it.
@immutable
class RedactedPage {
  const RedactedPage({
    required this.pageIndex,
    required this.imagePath,
    required this.areas,
  });

  final int pageIndex;

  /// A render of the page produced on the platform thread, in the orientation
  /// a reader sees — `/Rotate` has already been applied by the rasteriser.
  final String imagePath;

  /// Normalised 0–1 against that render.
  final List<Rect> areas;
}

@immutable
class RedactRequest {
  const RedactRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.pages,
    this.password,
  });

  final String sourcePath;
  final String outputPath;

  /// One entry per page that carries at least one area. Pages absent from this
  /// list are copied through untouched.
  final List<RedactedPage> pages;

  final String? password;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Removes content by rebuilding the pages that carry it.
///
/// **Why a black rectangle is not a redaction.** Drawing an opaque box over a
/// paragraph leaves the paragraph in the file: any reader can select the text
/// under the box, and any extractor will hand it over. Whole newspapers have
/// been embarrassed by exactly this. So the marked pages are not drawn on —
/// they are replaced. Each one arrives here as a bitmap rendered from the
/// original, the marked rectangles are filled in the *pixels*, and the result
/// becomes the page. What was under the box no longer exists anywhere in the
/// output.
///
/// **The costs, both of which the screen states before running.** A redacted
/// page becomes an image: its text is no longer selectable or searchable, and
/// it is larger. And because the output is a new document assembled from
/// templates, annotations, links, outlines and form fields do not survive —
/// the same limit merge and crop carry, for the same reason.
///
/// Pages with no marked areas keep their text; only what was touched is
/// flattened.
EngineOutcome runRedactJob(IsolateJob<RedactRequest> job) {
  final RedactRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }
  if (request.pages.isEmpty) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  PdfDocument? source;
  final PdfDocument output = PdfDocument();

  try {
    source = openPdf(file, request.password);
    clearPageMargins(output);

    final int total = source.pages.count;
    if (total == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    final Map<int, RedactedPage> byIndex = <int, RedactedPage>{
      for (final RedactedPage page in request.pages) page.pageIndex: page,
    };

    for (int i = 0; i < total; i++) {
      job.report(
        JobProgress(
          fraction: i / total,
          label: byIndex.containsKey(i)
              ? 'Removing content from page ${i + 1}'
              : 'Copying page ${i + 1}',
          step: i + 1,
          total: total,
        ),
      );

      final PdfPage page = source.pages[i];
      final RedactedPage? redacted = byIndex[i];
      if (redacted == null) {
        copyPageInto(output, page);
        continue;
      }

      final Uint8List? flattened = _blackOut(redacted);
      if (flattened == null) {
        // Refusing is the only safe answer. Copying the page through would
        // produce a document that looks redacted in the page list and is not,
        // which is worse than no output at all.
        return EngineOutcome.failure(
          EngineError.corruptDocument,
          detail: 'Page ${i + 1} could not be rebuilt',
        );
      }

      addFullBleedPage(
        output,
        flattened,
        displaySizeOf(page.size, page.rotation),
      );
    }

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

/// Fills the marked rectangles in the page's pixels.
///
/// Returns null when the render cannot be decoded, which the caller turns into
/// a failed job rather than an unredacted page.
Uint8List? _blackOut(RedactedPage page) {
  final File image = File(page.imagePath);
  if (!image.existsSync()) return null;

  try {
    final img.Image? decoded = img.decodeImage(image.readAsBytesSync());
    if (decoded == null) return null;

    for (final Rect area in page.areas) {
      final int left = (area.left * decoded.width).floor().clamp(
        0,
        decoded.width - 1,
      );
      final int top = (area.top * decoded.height).floor().clamp(
        0,
        decoded.height - 1,
      );
      final int right = (area.right * decoded.width).ceil().clamp(
        0,
        decoded.width - 1,
      );
      final int bottom = (area.bottom * decoded.height).ceil().clamp(
        0,
        decoded.height - 1,
      );
      if (right <= left || bottom <= top) continue;

      img.fillRect(
        decoded,
        x1: left,
        y1: top,
        x2: right,
        y2: bottom,
        color: img.ColorRgb8(0, 0, 0),
      );
    }

    // JPEG, not PNG: the page is a photograph of text now, and PNG would make
    // a 200dpi A4 page several megabytes. The pixels under the boxes are
    // already black before the encoder ever sees them, so the lossy step
    // cannot leak anything back.
    return img.encodeJpg(decoded, quality: 85);
  } catch (_) {
    return null;
  }
}
