import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------
//
// The engine's own vocabulary for "something drawn on a page". Deliberately
// not the `PlacedElement` hierarchy from the annotations feature: the engine
// must not depend on a feature, and a flat record with a kind tag crosses the
// isolate boundary without any question about what is sendable.

/// What a [StampItem] draws.
enum StampKind { ink, line, arrow, rectangle, ellipse, text, image }

/// One thing to draw on one page, in normalised display coordinates.
@immutable
class StampItem {
  const StampItem({
    required this.kind,
    required this.pageIndex,
    required this.colour,
    this.points = const <Offset>[],
    this.rect = Rect.zero,
    this.strokeWidth = 0.004,
    this.fillColour,
    this.text = '',
    this.fontSize = 0.02,
    this.isBold = false,
    this.isItalic = false,
    this.imagePath,
  });

  final StampKind kind;
  final int pageIndex;

  /// ARGB.
  final int colour;

  /// Ink path, or the two drag points of a shape.
  final List<Offset> points;

  /// Bounding rectangle for text and images.
  final Rect rect;

  /// Fraction of the page width.
  final double strokeWidth;

  final int? fillColour;
  final String text;

  /// Fraction of the page height.
  final double fontSize;

  final bool isBold;
  final bool isItalic;
  final String? imagePath;
}

@immutable
class StampRequest {
  const StampRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.items,
    this.password,
  });

  final String sourcePath;
  final String outputPath;
  final List<StampItem> items;
  final String? password;
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

/// Draws ink, shapes, text and images into an existing PDF.
///
/// This is the write half of the drawing tools. Everything is painted into the
/// loaded document's content stream and the document is re-saved, so the
/// original page content, its annotations and its bookmarks all survive — the
/// lossless path, the same one delete and rotate use.
///
/// What it does *not* produce is PDF annotation objects. A highlight added here
/// is ink on the page, not a `/Highlight` annotation another reader could
/// select and delete. That is the deliberate trade: the marks are permanent and
/// render identically everywhere, which is what someone signing a form wants.
/// The `annotate` tool, which does create real annotation objects, goes through
/// the viewer instead.
EngineOutcome runStampJob(IsolateJob<StampRequest> job) {
  final StampRequest request = job.argument;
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

    final Map<int, List<StampItem>> byPage = <int, List<StampItem>>{};
    for (final StampItem item in request.items) {
      if (item.pageIndex < 0 || item.pageIndex >= pageCount) continue;
      byPage.putIfAbsent(item.pageIndex, () => <StampItem>[]).add(item);
    }

    if (byPage.isEmpty) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    int done = 0;
    for (final MapEntry<int, List<StampItem>> entry in byPage.entries) {
      job.report(
        JobProgress(
          fraction: done / byPage.length,
          label: 'Drawing on page ${entry.key + 1}',
          step: done + 1,
          total: byPage.length,
        ),
      );
      _drawOnPage(document.pages[entry.key], entry.value);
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

void _drawOnPage(PdfPage page, List<StampItem> items) {
  final Size size = page.size;
  final PdfPageRotateAngle rotation = page.rotation;

  for (final StampItem item in items) {
    final PdfGraphics graphics = page.graphics..save();
    try {
      switch (item.kind) {
        case StampKind.ink:
          _drawInk(graphics, item, size, rotation);
        case StampKind.line:
        case StampKind.arrow:
          _drawLineOrArrow(graphics, item, size, rotation);
        case StampKind.rectangle:
        case StampKind.ellipse:
          _drawClosedShape(graphics, item, size, rotation);
        case StampKind.text:
          _drawText(graphics, item, size, rotation);
        case StampKind.image:
          _drawImage(graphics, item, size, rotation);
      }
    } finally {
      graphics.restore();
    }
  }
}

void _drawInk(
  PdfGraphics graphics,
  StampItem item,
  Size size,
  PdfPageRotateAngle rotation,
) {
  if (item.points.isEmpty) return;

  final List<Offset> points = item.points
      .map((Offset p) => _toPagePoint(p, rotation, size))
      .toList(growable: false);

  final PdfPen pen = _penFor(item, size);

  // A single tap is a dot, not a stroke. Without this it would vanish, and a
  // full stop or the dot of an "i" is a real thing to draw.
  if (points.length == 1) {
    final double radius = pen.width / 2;
    graphics.drawEllipse(
      Rect.fromCircle(center: points.first, radius: radius),
      brush: PdfSolidBrush(pdfColourOf(item.colour)),
    );
    return;
  }

  // One path built from consecutive segments rather than a polyline helper:
  // `PdfPath.addLines` is on Syncfusion's internal helper class, not the public
  // path. Round caps and joins hide the seams between segments.
  final PdfPath path = PdfPath();
  for (int i = 1; i < points.length; i++) {
    path.addLine(points[i - 1], points[i]);
  }
  graphics.drawPath(path, pen: pen);
}

void _drawLineOrArrow(
  PdfGraphics graphics,
  StampItem item,
  Size size,
  PdfPageRotateAngle rotation,
) {
  if (item.points.length < 2) return;

  final Offset start = _toPagePoint(item.points.first, rotation, size);
  final Offset end = _toPagePoint(item.points.last, rotation, size);
  final PdfPen pen = _penFor(item, size);

  graphics.drawLine(pen, start, end);
  if (item.kind != StampKind.arrow) return;

  // The head is sized from the stroke so a thick arrow does not end in a
  // needle, and clamped so a very short arrow is not all head.
  final double length = (end - start).distance;
  if (length < 1) return;

  final double head = math.min(pen.width * 4 + 4, length * 0.4);
  final double angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
  const double spread = math.pi / 7;

  for (final double side in <double>[-1, 1]) {
    final double a = angle + math.pi + side * spread;
    graphics.drawLine(
      pen,
      end,
      Offset(end.dx + head * math.cos(a), end.dy + head * math.sin(a)),
    );
  }
}

void _drawClosedShape(
  PdfGraphics graphics,
  StampItem item,
  Size size,
  PdfPageRotateAngle rotation,
) {
  if (item.points.length < 2) return;

  final Rect bounds = _toPageRect(
    Rect.fromPoints(item.points.first, item.points.last),
    rotation,
    size,
  );
  if (bounds.width < 0.5 || bounds.height < 0.5) return;

  final PdfPen pen = _penFor(item, size);
  final PdfBrush? brush = item.fillColour == null
      ? null
      : PdfSolidBrush(pdfColourOf(item.fillColour!));

  if (item.kind == StampKind.rectangle) {
    graphics.drawRectangle(pen: pen, brush: brush, bounds: bounds);
  } else {
    graphics.drawEllipse(bounds, pen: pen, brush: brush);
  }
}

void _drawText(
  PdfGraphics graphics,
  StampItem item,
  Size size,
  PdfPageRotateAngle rotation,
) {
  final String text = item.text.trim();
  if (text.isEmpty) return;

  final Rect bounds = _toPageRect(item.rect, rotation, size);
  if (bounds.width < 1 || bounds.height < 1) return;

  // Font size is normalised against the page height, so text placed on a
  // preview keeps its proportion whatever the page's real dimensions are.
  final double fontSize = (item.fontSize * size.height).clamp(4.0, 400.0);

  graphics.drawString(
    text,
    pdfStandardFont(fontSize, isBold: item.isBold, isItalic: item.isItalic),
    brush: PdfSolidBrush(pdfColourOf(item.colour)),
    bounds: bounds,
    format: PdfStringFormat(
      alignment: PdfTextAlignment.left,
      lineAlignment: PdfVerticalAlignment.top,
      wordWrap: PdfWordWrapType.word,
    ),
  );
}

void _drawImage(
  PdfGraphics graphics,
  StampItem item,
  Size size,
  PdfPageRotateAngle rotation,
) {
  final String? path = item.imagePath;
  if (path == null) return;

  final File image = File(path);
  if (!image.existsSync()) return;

  final Rect bounds = _toPageRect(item.rect, rotation, size);
  if (bounds.width < 1 || bounds.height < 1) return;

  try {
    graphics.drawImage(PdfBitmap(image.readAsBytesSync()), bounds);
  } catch (_) {
    // A signature that will not decode is not worth failing the whole save
    // for; every other mark on the document is still valid.
  }
}

// ---------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------
//
// Everything arrives normalised against the page *as displayed*, because that
// is what the editor drew on. The content stream has no rotation applied, so a
// page carrying `/Rotate` needs its coordinates turned back — the same
// conversion the OCR text layer does, for the same reason.

Offset _toPagePoint(Offset display, PdfPageRotateAngle rotation, Size size) {
  final Offset content = _unrotate(display, rotation);
  return Offset(content.dx * size.width, content.dy * size.height);
}

Rect _toPageRect(Rect display, PdfPageRotateAngle rotation, Size size) {
  final Offset a = _unrotate(display.topLeft, rotation);
  final Offset b = _unrotate(display.bottomRight, rotation);
  return Rect.fromPoints(
    Offset(a.dx * size.width, a.dy * size.height),
    Offset(b.dx * size.width, b.dy * size.height),
  );
}

Offset _unrotate(Offset display, PdfPageRotateAngle rotation) =>
    switch (rotation) {
      PdfPageRotateAngle.rotateAngle0 => display,
      PdfPageRotateAngle.rotateAngle90 => Offset(display.dy, 1 - display.dx),
      PdfPageRotateAngle.rotateAngle180 => Offset(
        1 - display.dx,
        1 - display.dy,
      ),
      PdfPageRotateAngle.rotateAngle270 => Offset(1 - display.dy, display.dx),
    };

// ---------------------------------------------------------------------------
// Style
// ---------------------------------------------------------------------------

/// Stroke widths are a fraction of the page width, so a line drawn on a
/// preview looks the same weight on the finished page whatever its size.
PdfPen _penFor(StampItem item, Size size) => PdfPen(
  pdfColourOf(item.colour),
  width: (item.strokeWidth * size.width).clamp(0.3, 60.0),
  lineCap: PdfLineCap.round,
  lineJoin: PdfLineJoin.round,
);
