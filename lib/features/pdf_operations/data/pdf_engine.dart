import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import '../domain/page_layout.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------
//
// Everything crossing the isolate boundary below is built from `String`, `int`,
// `double`, `bool` and lists of those. Nothing here references a `File`, a
// domain object or a Riverpod type, because an isolate argument must be
// sendable and because keeping the wire format primitive is what lets the entry
// points stay top-level functions with no captured state.

/// Why an operation could not complete, in a form that survives the port.
///
/// Errors are *returned* rather than thrown. An uncaught throw in an isolate
/// reaches the parent as `[error.toString(), stack.toString()]` — two strings —
/// which would collapse "wrong password" and "out of disk" into the same
/// unknown failure. A returned code keeps the distinction the UI needs.
enum EngineError {
  passwordRequired,
  corruptDocument,
  sourceMissing,
  emptyResult,
  writeFailed,

  /// The job ran to completion and produced nothing worth keeping — a
  /// compression that made the file no smaller. Distinct from a failure the
  /// user could act on, because there is nothing wrong with either the document
  /// or the request; the honest answer is simply "there is no saving here".
  nothingGained,

  unknown,
}

/// What an engine entry point returns: paths, or a reason there are none.
@immutable
class EngineOutcome {
  const EngineOutcome.success({
    required this.outputPaths,
    this.pageCount = 0,
    this.skippedPages = 0,
  }) : error = null,
       detail = null;

  const EngineOutcome.failure(this.error, {this.detail})
    : outputPaths = const <String>[],
      pageCount = 0,
      skippedPages = 0;

  final List<String> outputPaths;

  /// Pages in the output, when exactly one document was produced.
  final int pageCount;

  /// Pages the job could not carry across and left out.
  ///
  /// Non-zero only where dropping a page is a legitimate outcome rather than a
  /// failure — repair salvaging what it can. Everywhere else a page that cannot
  /// be processed fails the whole job, because silently short output is the
  /// worst thing a document tool can produce.
  final int skippedPages;

  final EngineError? error;

  /// Free text for the log, never shown to the user verbatim.
  final String? detail;

  bool get isFailure => error != null;
}

@immutable
class MergeRequest {
  const MergeRequest({
    required this.sourcePaths,
    required this.passwords,
    required this.outputPath,
  });

  final List<String> sourcePaths;

  /// Parallel to [sourcePaths]; null where the document is not encrypted.
  final List<String?> passwords;

  final String outputPath;
}

/// The general single-source page operation: keep these source pages, in this
/// order, each turned by this many quarter turns.
@immutable
class PlanRequest {
  const PlanRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.sourceIndices,
    required this.quarterTurns,
    this.password,
  });

  final String sourcePath;
  final String outputPath;

  /// Zero-based source indices, in output order.
  final List<int> sourceIndices;

  /// Parallel to [sourceIndices]: additional clockwise quarter turns.
  final List<int> quarterTurns;

  final String? password;
}

@immutable
class SplitRequest {
  const SplitRequest({
    required this.sourcePath,
    required this.outputPaths,
    required this.partIndices,
    this.password,
  });

  final String sourcePath;

  /// Parallel to [partIndices]; one output file per part.
  final List<String> outputPaths;

  /// One list of zero-based source indices per output file.
  final List<List<int>> partIndices;

  final String? password;
}

@immutable
class CropRequest {
  const CropRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.pageIndices,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.password,
  });

  final String sourcePath;
  final String outputPath;

  /// Zero-based indices to crop. Empty means every page.
  final List<int> pageIndices;

  /// Fractions of the page, as the *reader* sees it — rotation is undone
  /// internally so a user who drags the top handle trims the top of what is on
  /// screen, not the top of the unrotated content box.
  final double left;
  final double top;
  final double right;
  final double bottom;

  final String? password;
}

@immutable
class InspectRequest {
  const InspectRequest(this.path, this.password);

  final String path;
  final String? password;
}

/// Builds a PDF out of images — a finished scan, or the Phase 8 image tool.
///
/// [PageLayout] travels whole rather than being flattened into primitives. It
/// is an immutable value of enums and a double, so it sends cleanly, and its
/// `pageSizeFor` / `placementFor` are the *only* implementation of the layout
/// rules. Recomputing them here from loose fields would let the engine and the
/// UI's preview disagree, which is the one bug a preview exists to prevent.
@immutable
class ImagesToPdfRequest {
  const ImagesToPdfRequest({
    required this.imagePaths,
    required this.outputPath,
    required this.layout,
  });

  final List<String> imagePaths;
  final String outputPath;
  final PageLayout layout;
}

// ---------------------------------------------------------------------------
// Entry points
// ---------------------------------------------------------------------------
//
// Each must be a top-level function: `Isolate.spawn` sends the function
// reference itself, and a closure or instance method would fail at the port.

/// Concatenates documents into one.
///
/// Syncfusion's Flutter PDF library has no page-import API — the .NET
/// `ImportPageRange` has no counterpart here — so every merged page is copied
/// as a form XObject via [PdfPage.createTemplate]. That keeps text and vectors
/// as vectors (nothing is rasterised) but does not carry across annotations,
/// links, bookmarks or form fields. Those need real annotation objects, which Phase 5 handles through the viewer; pretending
/// otherwise here would produce silently lossy output.
EngineOutcome runMergeJob(IsolateJob<MergeRequest> job) {
  final MergeRequest request = job.argument;
  final PdfDocument output = PdfDocument();

  try {
    clearPageMargins(output);

    int written = 0;
    final int totalSources = request.sourcePaths.length;

    for (int s = 0; s < totalSources; s++) {
      final String path = request.sourcePaths[s];
      final File file = File(path);
      if (!file.existsSync()) {
        return const EngineOutcome.failure(EngineError.sourceMissing);
      }

      job.report(
        JobProgress(
          fraction: s / totalSources,
          label: 'Merging document ${s + 1} of $totalSources',
          step: s + 1,
          total: totalSources,
        ),
      );

      PdfDocument? source;
      try {
        source = openPdf(file, request.passwords[s]);
        for (int i = 0; i < source.pages.count; i++) {
          copyPageInto(output, source.pages[i]);
          written++;
        }
      } on PdfEngineException catch (e) {
        return EngineOutcome.failure(e.error, detail: path);
      } finally {
        source?.dispose();
      }
    }

    if (written == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    return writeBuiltPdf(output, request.outputPath, pageCount: written);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    output.dispose();
  }
}

/// Applies a page plan — the operation behind organise, delete, extract and
/// rotate, which are all the same thing described differently.
///
/// Two strategies, chosen by what the plan actually asks for:
///
///  * **Prune in place** when the kept pages stay in source order with no
///    duplicates. The loaded document is edited and re-saved, so annotations,
///    links, outlines and form fields survive. Rotation is applied by setting
///    `/Rotate`, which is what a rotation *is*.
///  * **Rebuild** when pages are reordered or duplicated, because there is no
///    page-move API to prune with. Same fidelity caveat as [runMergeJob].
///
/// The distinction is worth the branch: the lossless path covers delete,
/// extract and rotate — the three most-used tools of the four.
EngineOutcome runPlanJob(IsolateJob<PlanRequest> job) {
  final PlanRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }
  if (request.sourceIndices.isEmpty) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  PdfDocument? source;
  try {
    source = openPdf(file, request.password);
    final int pageCount = source.pages.count;

    for (final int index in request.sourceIndices) {
      if (index < 0 || index >= pageCount) {
        return EngineOutcome.failure(
          EngineError.emptyResult,
          detail: 'Page ${index + 1} is outside a $pageCount-page document',
        );
      }
    }

    return _isAscendingAndUnique(request.sourceIndices)
        ? _prunePlan(job, source, request)
        : _rebuildPlan(job, source, request);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    source?.dispose();
  }
}

/// Writes one output file per part, each a lossless prune of the source.
///
/// The source is re-parsed for every part. That is deliberate: a `PdfDocument`
/// cannot be rewound once pages have been removed from it, and the alternative
/// — rebuilding each part from templates — would drop annotations from every
/// split file. Parsing dominates the cost, so progress is reported per part.
EngineOutcome runSplitJob(IsolateJob<SplitRequest> job) {
  final SplitRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }
  if (request.partIndices.isEmpty) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  final List<String> written = <String>[];

  try {
    final Uint8List bytes = file.readAsBytesSync();
    final int parts = request.partIndices.length;

    for (int part = 0; part < parts; part++) {
      job.report(
        JobProgress(
          fraction: part / parts,
          label: 'Writing part ${part + 1} of $parts',
          step: part + 1,
          total: parts,
        ),
      );

      final Set<int> keep = request.partIndices[part].toSet();
      if (keep.isEmpty) continue;

      // A fresh copy per part: Syncfusion reads lazily from the buffer it was
      // given, so handing the same list to a second document after the first
      // has been edited is not safe.
      PdfDocument? document;
      try {
        document = openPdfBytes(Uint8List.fromList(bytes), request.password);
        for (int i = document.pages.count - 1; i >= 0; i--) {
          if (!keep.contains(i)) document.pages.removeAt(i);
        }
        if (document.pages.count == 0) continue;
        _writeBytes(document.saveSync(), request.outputPaths[part]);
        written.add(request.outputPaths[part]);
      } finally {
        document?.dispose();
      }
    }

    if (written.isEmpty) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    job.report(const JobProgress(fraction: 1, label: 'Finishing up'));
    return EngineOutcome.success(outputPaths: written);
  } on PdfEngineException catch (e) {
    _cleanUp(written);
    return EngineOutcome.failure(e.error, detail: request.sourcePath);
  } catch (error) {
    _cleanUp(written);
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  }
}

/// Trims the page boxes down to the requested rectangle.
///
/// Implemented by rebuilding: Syncfusion exposes no setter for a loaded page's
/// crop box, so each cropped page becomes a smaller page with the original
/// drawn into it at a negative offset. Content outside the new box is clipped
/// so it cannot be recovered by dragging the box back out — which is what a
/// user cropping a document expects, and the reason crop is not offered as a
/// "reversible" operation in the UI.
EngineOutcome runCropJob(IsolateJob<CropRequest> job) {
  final CropRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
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

    final Set<int> targets = request.pageIndices.isEmpty
        ? <int>{for (int i = 0; i < total; i++) i}
        : request.pageIndices.toSet();

    for (int i = 0; i < total; i++) {
      if (i % 4 == 0) {
        job.report(
          JobProgress(
            fraction: i / total,
            label: 'Cropping page ${i + 1} of $total',
            step: i + 1,
            total: total,
          ),
        );
      }

      final PdfPage page = source.pages[i];
      if (!targets.contains(i)) {
        copyPageInto(output, page);
        continue;
      }

      // The handles the user dragged were over the rotated page, so undo the
      // rotation before applying the insets to the content box.
      final _Insets insets = _Insets(
        request.left,
        request.top,
        request.right,
        request.bottom,
      ).unrotate(page.rotation);

      final Size size = page.size;
      final double width = size.width * (1 - insets.left - insets.right);
      final double height = size.height * (1 - insets.top - insets.bottom);
      if (width <= 1 || height <= 1) {
        return const EngineOutcome.failure(EngineError.emptyResult);
      }

      output.pageSettings
        ..size = Size(width, height)
        ..rotate = page.rotation;

      output.pages.add().graphics
        ..setClip(bounds: Rect.fromLTWH(0, 0, width, height))
        ..drawPdfTemplate(
          page.createTemplate(),
          Offset(-size.width * insets.left, -size.height * insets.top),
          size,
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

/// One recognised line to place on the page.
///
/// Geometry is normalised 0–1 against the page *as displayed*, which is the
/// space OCR saw. The entry point undoes any `/Rotate` before drawing.
@immutable
class TextLayerItem {
  const TextLayerItem({
    required this.text,
    required this.pageIndex,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final String text;
  final int pageIndex;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

@immutable
class TextLayerRequest {
  const TextLayerRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.items,
    this.password,
  });

  final String sourcePath;
  final String outputPath;
  final List<TextLayerItem> items;
  final String? password;
}

/// Writes recognised text invisibly over the page it came from.
///
/// The point is a document that stays a scan to look at but behaves like text:
/// selectable, copyable, and findable by any reader's search — not just ours.
///
/// **How the text is hidden.** PDF has a text rendering mode 3 that means
/// "neither fill nor stroke", which is what a purpose-built OCR writer uses.
/// Syncfusion's Flutter API does not expose it — `drawString` substitutes a
/// black brush when given neither pen nor brush — so this draws at zero alpha
/// instead. The text is equally invisible and equally extractable; the only
/// difference is that a renderer must honour the graphics state, which every
/// real one does.
///
/// This edits the loaded document rather than rebuilding it, so the scan's own
/// page content, annotations and bookmarks all survive.
EngineOutcome runTextLayerJob(IsolateJob<TextLayerRequest> job) {
  final TextLayerRequest request = job.argument;
  final File file = File(request.sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }
  if (request.items.isEmpty) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  PdfDocument? document;
  try {
    document = openPdf(file, request.password);
    final int pageCount = document.pages.count;

    final Map<int, List<TextLayerItem>> byPage = <int, List<TextLayerItem>>{};
    for (final TextLayerItem item in request.items) {
      if (item.pageIndex < 0 || item.pageIndex >= pageCount) continue;
      byPage.putIfAbsent(item.pageIndex, () => <TextLayerItem>[]).add(item);
    }

    if (byPage.isEmpty) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    int done = 0;
    for (final MapEntry<int, List<TextLayerItem>> entry in byPage.entries) {
      job.report(
        JobProgress(
          fraction: done / byPage.length,
          label: 'Adding text to page ${entry.key + 1}',
          step: done + 1,
          total: byPage.length,
        ),
      );
      _drawTextLayer(document.pages[entry.key], entry.value);
      done++;
    }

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

void _drawTextLayer(PdfPage page, List<TextLayerItem> items) {
  final Size size = page.size;

  // Zero alpha for both stroke and fill: the text contributes nothing visually
  // but every extractor still sees it.
  final PdfGraphics graphics = page.graphics
    ..save()
    ..setTransparency(0);

  for (final TextLayerItem item in items) {
    final String text = item.text.trim();
    if (text.isEmpty) continue;

    final Rect box = _toContentRect(item, page.rotation, size);
    if (box.width <= 1 || box.height <= 1) continue;

    // Size to the line's height first — that is what makes a selection
    // rectangle line up with the ink underneath it.
    double fontSize = (box.height * 0.82).clamp(1.0, 400.0);
    PdfFont font = PdfStandardFont(PdfFontFamily.helvetica, fontSize);

    // Then shrink if the string would overrun its box. Overflowing text would
    // make a double-click select words from the next column.
    final double measured = font.measureString(text).width;
    if (measured > box.width && measured > 0) {
      fontSize = (fontSize * box.width / measured).clamp(1.0, 400.0);
      font = PdfStandardFont(PdfFontFamily.helvetica, fontSize);
    }

    graphics.drawString(
      text,
      font,
      brush: PdfBrushes.black,
      bounds: Rect.fromLTWH(box.left, box.top, box.width, box.height),
    );
  }

  graphics.restore();
}

/// Maps a normalised rectangle in *display* space onto the page's content box.
///
/// OCR ran against a render, which already had `/Rotate` applied. The content
/// stream this text is written into has not, so a page carrying a rotation
/// needs the coordinates turned back the other way — otherwise every line on a
/// rotated scan lands ninety degrees out from the ink it describes.
Rect _toContentRect(
  TextLayerItem item,
  PdfPageRotateAngle rotation,
  Size size,
) {
  final List<Offset> corners = <Offset>[
    Offset(item.left, item.top),
    Offset(item.right, item.bottom),
  ].map((Offset p) => _unrotatePoint(p, rotation)).toList();

  final double left = corners[0].dx < corners[1].dx
      ? corners[0].dx
      : corners[1].dx;
  final double right = corners[0].dx < corners[1].dx
      ? corners[1].dx
      : corners[0].dx;
  final double top = corners[0].dy < corners[1].dy
      ? corners[0].dy
      : corners[1].dy;
  final double bottom = corners[0].dy < corners[1].dy
      ? corners[1].dy
      : corners[0].dy;

  return Rect.fromLTRB(
    left * size.width,
    top * size.height,
    right * size.width,
    bottom * size.height,
  );
}

/// Inverse of the rotation a viewer applies, in normalised coordinates.
Offset _unrotatePoint(Offset display, PdfPageRotateAngle rotation) =>
    switch (rotation) {
      PdfPageRotateAngle.rotateAngle0 => display,
      PdfPageRotateAngle.rotateAngle90 => Offset(display.dy, 1 - display.dx),
      PdfPageRotateAngle.rotateAngle180 => Offset(
        1 - display.dx,
        1 - display.dy,
      ),
      PdfPageRotateAngle.rotateAngle270 => Offset(1 - display.dy, display.dx),
    };

/// Assembles images into a paged PDF.
///
/// Each image is embedded as-is: Syncfusion writes a JPEG straight through as a
/// `DCTDecode` stream, so a scan is not decoded and re-encoded on the way in.
/// That matters for both size and quality — a re-encode would cost generation
/// loss on every page for no benefit.
EngineOutcome runImagesToPdfJob(IsolateJob<ImagesToPdfRequest> job) {
  final ImagesToPdfRequest request = job.argument;
  if (request.imagePaths.isEmpty) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  final PdfDocument output = PdfDocument();
  try {
    clearPageMargins(output);

    final int total = request.imagePaths.length;
    int written = 0;

    for (int i = 0; i < total; i++) {
      job.report(
        JobProgress(
          fraction: i / total,
          label: 'Adding page ${i + 1} of $total',
          step: i + 1,
          total: total,
        ),
      );

      final File file = File(request.imagePaths[i]);
      if (!file.existsSync()) continue;

      final PdfBitmap bitmap;
      try {
        bitmap = PdfBitmap(file.readAsBytesSync());
      } catch (_) {
        // One unreadable capture must not discard the rest of the batch; a
        // scan of twenty pages where page six is corrupt should still produce
        // nineteen good ones.
        continue;
      }

      final Size pageSize = request.layout.pageSizeFor(
        bitmap.width,
        bitmap.height,
      );
      final Rect placement = request.layout.placementFor(
        pageSize,
        bitmap.width,
        bitmap.height,
      );

      output.pageSettings
        ..size = pageSize
        ..rotate = PdfPageRotateAngle.rotateAngle0;

      output.pages.add().graphics
        // Clips the overflow that `ImageFit.cover` deliberately produces.
        ..setClip(bounds: Rect.fromLTWH(0, 0, pageSize.width, pageSize.height))
        ..drawImage(bitmap, placement);

      written++;
    }

    if (written == 0) {
      return const EngineOutcome.failure(EngineError.corruptDocument);
    }

    return writeBuiltPdf(output, request.outputPath, pageCount: written);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    output.dispose();
  }
}

/// Page count only, for a file the library has not catalogued yet.
///
/// Runs through `compute` rather than [IsolateRunner.runWithProgress]: there is
/// no progress to report and the answer arrives in milliseconds.
int readPageCount(InspectRequest request) {
  final File file = File(request.path);
  if (!file.existsSync()) return 0;

  PdfDocument? document;
  try {
    document = openPdf(file, request.password);
    return document.pages.count;
  } on PdfEngineException {
    return 0;
  } catch (_) {
    return 0;
  } finally {
    document?.dispose();
  }
}

// ---------------------------------------------------------------------------
// Strategies
// ---------------------------------------------------------------------------

/// The lossless path: delete what the plan drops, rotate what it turns.
EngineOutcome _prunePlan(
  IsolateJob<PlanRequest> job,
  PdfDocument source,
  PlanRequest request,
) {
  final int total = source.pages.count;
  final Map<int, int> turnsByIndex = <int, int>{
    for (int i = 0; i < request.sourceIndices.length; i++)
      request.sourceIndices[i]: request.quarterTurns[i],
  };

  job.report(const JobProgress(fraction: 0.1, label: 'Preparing pages'));

  // Rotate before removing: indices still line up with the source document.
  for (final MapEntry<int, int> entry in turnsByIndex.entries) {
    if (entry.value % 4 == 0) continue;
    final PdfPage page = source.pages[entry.key];
    page.rotation = _rotateBy(page.rotation, entry.value);
  }

  job.report(const JobProgress(fraction: 0.4, label: 'Removing pages'));

  for (int i = total - 1; i >= 0; i--) {
    if (!turnsByIndex.containsKey(i)) source.pages.removeAt(i);
  }

  if (source.pages.count == 0) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  job.report(const JobProgress(fraction: 0.7, label: 'Saving'));
  return writeLoadedPdf(
    source,
    request.outputPath,
    pageCount: source.pages.count,
  );
}

/// The rebuild path, used when pages move or repeat.
EngineOutcome _rebuildPlan(
  IsolateJob<PlanRequest> job,
  PdfDocument source,
  PlanRequest request,
) {
  final PdfDocument output = PdfDocument();
  try {
    clearPageMargins(output);

    final int total = request.sourceIndices.length;
    for (int i = 0; i < total; i++) {
      if (i % 4 == 0) {
        job.report(
          JobProgress(
            fraction: i / total,
            label: 'Arranging page ${i + 1} of $total',
            step: i + 1,
            total: total,
          ),
        );
      }
      copyPageInto(
        output,
        source.pages[request.sourceIndices[i]],
        extraQuarterTurns: request.quarterTurns[i],
      );
    }

    return writeBuiltPdf(output, request.outputPath, pageCount: total);
  } finally {
    output.dispose();
  }
}

// ---------------------------------------------------------------------------
// Shared helpers
// ---------------------------------------------------------------------------

/// Copies one page of a loaded document into [output] as a new page.
///
/// The source rotation is composed with [extraQuarterTurns] and carried across
/// as the new page's `/Rotate` rather than baked into a graphics transform.
/// That matters: `/Rotate` has one unambiguous meaning in the PDF spec, whereas
/// a rotate-then-translate on the content stream has to agree with the
/// library's idea of which way is clockwise, and a sign error there is a bug
/// nobody notices until a user rotates a page the wrong way.
void copyPageInto(
  PdfDocument output,
  PdfPage page, {
  int extraQuarterTurns = 0,
}) {
  final Size size = page.size;
  output.pageSettings
    ..size = size
    ..rotate = _rotateBy(page.rotation, extraQuarterTurns);
  output.pages.add().graphics.drawPdfTemplate(
    page.createTemplate(),
    Offset.zero,
    size,
  );
}

/// Adds [bytes] as a page of [size] with the image covering it edge to edge.
///
/// The rebuild path shared by redaction and lossy compression: both replace a
/// page with a render of it, and both must produce a page the same size the
/// reader saw. [size] is therefore the *display* size — the render already had
/// `/Rotate` applied by the rasteriser, so the new page carries no rotation of
/// its own. Setting both would turn the page twice, which looks like a bug in
/// the tool rather than in the arithmetic.
void addFullBleedPage(PdfDocument output, List<int> bytes, Size size) {
  output.pageSettings
    ..size = size
    ..rotate = PdfPageRotateAngle.rotateAngle0;

  output.pages.add().graphics.drawImage(
    PdfBitmap(bytes),
    Rect.fromLTWH(0, 0, size.width, size.height),
  );
}

/// Zero margins, so a drawn template lands at the page corner rather than
/// inside Syncfusion's default 40pt inset.
void clearPageMargins(PdfDocument document) {
  document.pageSettings.margins = PdfMargins()..all = 0;
}

/// ARGB to a `PdfColor`, alpha included — highlighter strokes and translucent
/// watermarks both rely on it.
PdfColor pdfColourOf(int argb) => PdfColor(
  (argb >> 16) & 0xFF,
  (argb >> 8) & 0xFF,
  argb & 0xFF,
  (argb >> 24) & 0xFF,
);

/// Helvetica at [size], in the requested weight.
///
/// Syncfusion takes a single style *or* a list, and bold-italic needs the list
/// — a detail worth writing down once rather than in every engine that draws
/// text.
PdfFont pdfStandardFont(
  double size, {
  bool isBold = false,
  bool isItalic = false,
}) => PdfStandardFont(
  PdfFontFamily.helvetica,
  size,
  style: isBold
      ? PdfFontStyle.bold
      : (isItalic ? PdfFontStyle.italic : PdfFontStyle.regular),
  multiStyle: isBold && isItalic
      ? const <PdfFontStyle>[PdfFontStyle.bold, PdfFontStyle.italic]
      : null,
);

// ---------------------------------------------------------------------------
// Display space
// ---------------------------------------------------------------------------
//
// A page's content stream knows nothing about `/Rotate`: the viewer applies it
// when rendering. So a footer written straight into the content of a page
// carrying `/Rotate 90` lands along what the reader sees as the *left* edge,
// reading sideways. Every tool that puts something where a *reader* expects it
// therefore has to work in display space and let the engine map it back.

/// The page's size as a reader sees it — width and height swapped on a quarter
/// or three-quarter turn.
Size displaySizeOf(Size content, PdfPageRotateAngle rotation) =>
    switch (rotation) {
      PdfPageRotateAngle.rotateAngle90 ||
      PdfPageRotateAngle.rotateAngle270 => Size(content.height, content.width),
      _ => content,
    };

/// Transforms [graphics] so that subsequent drawing coordinates are read as
/// display space: origin at the top-left of the page *as displayed*, x right,
/// y down, extents [displaySizeOf].
///
/// The matrices are derived from the same mapping `_unrotatePoint` uses for the
/// OCR text layer, so a rectangle placed here and a rectangle mapped there land
/// in the same place. Two rules make them readable:
///
///  * Syncfusion writes drawing points with the y negated over a base matrix
///    that puts the origin at the top of the page, so the frame these matrices
///    compose in is PDF's own y-up one.
///  * `cm` concatenates onto the current matrix, so the transform written
///    *last* is applied to a coordinate *first*. Translate then rotate
///    therefore reads as "rotate the point, then move it".
///
/// Call inside a `save()`/`restore()` pair; there is no way to undo it
/// otherwise.
void enterDisplaySpace(
  PdfGraphics graphics,
  PdfPageRotateAngle rotation,
  Size content,
) {
  switch (rotation) {
    case PdfPageRotateAngle.rotateAngle0:
      break;
    case PdfPageRotateAngle.rotateAngle90:
      graphics
        ..translateTransform(0, content.height)
        ..rotateTransform(-90);
    case PdfPageRotateAngle.rotateAngle180:
      graphics
        ..translateTransform(content.width, content.height)
        ..rotateTransform(180);
    case PdfPageRotateAngle.rotateAngle270:
      graphics
        ..translateTransform(content.width, 0)
        ..rotateTransform(90);
  }
}

PdfPageRotateAngle _rotateBy(PdfPageRotateAngle current, int quarterTurns) =>
    PdfPageRotateAngle.values[(current.index + quarterTurns) % 4];

/// Opens [file], raising [PdfEngineException] with a classified reason.
///
/// Public because this is not the only entry-point file over the same document
/// plumbing — `stamp_engine.dart`, `document_engine.dart`, `overlay_engine.dart`
/// and `redaction_engine.dart` all sit on it. The shared surface is deliberately
/// small: [openPdf], [openPdfBytes], [writeLoadedPdf], [writeBuiltPdf],
/// [classifyPdfError] and [PdfEngineException] for the document plumbing, plus
/// [copyPageInto], [addFullBleedPage] and [clearPageMargins] for the rebuild
/// path. Everything else — the plan strategies, the crop insets, the text-layer
/// geometry — stays private here.
PdfDocument openPdf(File file, String? password) =>
    openPdfBytes(file.readAsBytesSync(), password);

/// Opens a document held in memory.
///
/// Split out from [openPdf] for repair, which parses a *modified* copy of the
/// file's bytes — the same document with rubbish trimmed off either end — and
/// so has nothing on disk to open.
PdfDocument openPdfBytes(Uint8List bytes, String? password) {
  try {
    return password == null || password.isEmpty
        ? PdfDocument(inputBytes: bytes)
        : PdfDocument(inputBytes: bytes, password: password);
  } catch (error) {
    throw PdfEngineException(classifyPdfError(error));
  }
}

/// Saves a document this job *built*, resetting the rotation first.
///
/// The reset is not cosmetic. Syncfusion writes the document's final
/// `pageSettings` onto the root of the page tree, and a section whose own
/// rotation is zero writes no `/Rotate` of its own — so it would inherit
/// whatever the last page happened to set. Leaving the document at zero means
/// unrotated pages inherit zero and only rotated sections carry an override.
///
/// Loaded documents have no section collection at all, so they go through
/// [writeLoadedPdf] instead and their page tree is left exactly as parsed.
EngineOutcome writeBuiltPdf(
  PdfDocument document,
  String path, {
  int pageCount = 0,
  int skippedPages = 0,
}) {
  document.pageSettings.rotate = PdfPageRotateAngle.rotateAngle0;
  return writeLoadedPdf(
    document,
    path,
    pageCount: pageCount,
    skippedPages: skippedPages,
  );
}

/// Saves a document that was *loaded* — its page tree is written back exactly
/// as parsed, which is what keeps annotations and bookmarks intact.
EngineOutcome writeLoadedPdf(
  PdfDocument document,
  String path, {
  int pageCount = 0,
  int skippedPages = 0,
}) {
  try {
    _writeBytes(document.saveSync(), path);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: path);
  }
  return EngineOutcome.success(
    outputPaths: <String>[path],
    pageCount: pageCount,
    skippedPages: skippedPages,
  );
}

void _writeBytes(List<int> bytes, String path) {
  try {
    final File target = File(path);
    target.parent.createSync(recursive: true);
    target.writeAsBytesSync(bytes, flush: true);
  } catch (_) {
    throw const PdfEngineException(EngineError.writeFailed);
  }
}

/// Removes partial output after a failure part-way through a multi-file job.
void _cleanUp(List<String> paths) {
  for (final String path in paths) {
    try {
      final File file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Best effort — a leftover file is a smaller problem than masking the
      // failure that caused it.
    }
  }
}

bool _isAscendingAndUnique(List<int> indices) {
  for (int i = 1; i < indices.length; i++) {
    if (indices[i] <= indices[i - 1]) return false;
  }
  return true;
}

/// Syncfusion signals a wrong or missing password through the exception message
/// rather than a dedicated type, so the string is the only discriminator there
/// is. Matching on it is unpleasant but the alternative is telling a user with
/// a locked document that their file is corrupt.
EngineError classifyPdfError(Object error) {
  if (error is PdfEngineException) return error.error;
  if (error is FileSystemException) return EngineError.writeFailed;
  if (error is OutOfMemoryError) return EngineError.corruptDocument;

  final String message = error.toString().toLowerCase();
  if (message.contains('password') ||
      message.contains('encrypted') ||
      message.contains('cannot be opened')) {
    return EngineError.passwordRequired;
  }
  if (message.contains('invalid') ||
      message.contains('corrupt') ||
      message.contains('not a valid pdf') ||
      message.contains('unable to')) {
    return EngineError.corruptDocument;
  }
  return EngineError.unknown;
}

/// Internal control flow only — never escapes an entry point.
class PdfEngineException implements Exception {
  const PdfEngineException(this.error);

  final EngineError error;
}

/// Crop fractions in reader-facing orientation, with the rotation undone.
@immutable
class _Insets {
  const _Insets(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Maps insets expressed against the displayed page onto the content box.
  ///
  /// A page carrying `/Rotate 90` is drawn turned a quarter clockwise, so the
  /// edge the user calls "top" is the content box's left edge, and so on round.
  _Insets unrotate(PdfPageRotateAngle rotation) => switch (rotation) {
    PdfPageRotateAngle.rotateAngle0 => this,
    PdfPageRotateAngle.rotateAngle90 => _Insets(top, right, bottom, left),
    PdfPageRotateAngle.rotateAngle180 => _Insets(right, bottom, left, top),
    PdfPageRotateAngle.rotateAngle270 => _Insets(bottom, left, top, right),
  };
}
