import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/annotation_layer.dart';
import '../../domain/placed_element.dart';

/// Draws the placed elements over the page preview.
///
/// The on-screen twin of `stamp_engine.dart`. The two must agree — what the
/// user positions here is what lands in the PDF — so the geometry rules are
/// identical: normalised coordinates scaled by the canvas, stroke widths as a
/// fraction of the width, font size as a fraction of the height.
///
/// Text is the one thing that cannot match exactly. This paints with the app's
/// font and the engine writes Helvetica, so line breaks can fall differently.
/// The editor therefore shows the box, not just the glyphs, and the box is what
/// the engine honours.
class ElementPainter extends CustomPainter {
  const ElementPainter({
    required this.layer,
    required this.pageIndex,
    required this.selectedId,
    required this.stampImages,
    required this.handleColour,
  });

  final AnnotationLayer layer;
  final int pageIndex;
  final String? selectedId;

  /// Decoded signature images, keyed by path. Decoding is asynchronous and a
  /// painter is not, so the editor decodes ahead and passes the results in.
  final Map<String, ui.Image> stampImages;

  final Color handleColour;

  @override
  void paint(Canvas canvas, Size size) {
    for (final PlacedElement element in layer.onPage(pageIndex)) {
      switch (element) {
        case InkElement():
          _paintInk(canvas, size, element);
        case ShapeElement():
          _paintShape(canvas, size, element);
        case TextBoxElement():
          _paintText(canvas, size, element);
        case StampElement():
          _paintStamp(canvas, size, element);
      }

      if (element.id == selectedId) {
        _paintSelection(canvas, size, element);
      }
    }
  }

  void _paintInk(Canvas canvas, Size size, InkElement element) {
    if (element.points.isEmpty) return;

    final Paint paint = Paint()
      ..color = Color(element.colour)
      ..strokeWidth = element.strokeWidth * size.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // A single point is a dot; a polyline of one point paints nothing.
    if (element.points.length == 1) {
      canvas.drawCircle(
        _scale(element.points.first, size),
        paint.strokeWidth / 2,
        Paint()..color = Color(element.colour),
      );
      return;
    }

    final Path path = Path()
      ..moveTo(
        element.points.first.dx * size.width,
        element.points.first.dy * size.height,
      );
    for (final Offset point in element.points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  void _paintShape(Canvas canvas, Size size, ShapeElement element) {
    final Offset start = _scale(element.start, size);
    final Offset end = _scale(element.end, size);

    final Paint stroke = Paint()
      ..color = Color(element.colour)
      ..strokeWidth = element.strokeWidth * size.width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint? fill = element.fillColour == null
        ? null
        : (Paint()..color = Color(element.fillColour!));

    switch (element.kind) {
      case ShapeKind.line:
        canvas.drawLine(start, end, stroke);
      case ShapeKind.arrow:
        _paintArrow(canvas, start, end, stroke);
      case ShapeKind.rectangle:
        final Rect rect = Rect.fromPoints(start, end);
        if (fill != null) canvas.drawRect(rect, fill);
        canvas.drawRect(rect, stroke);
      case ShapeKind.ellipse:
        final Rect rect = Rect.fromPoints(start, end);
        if (fill != null) canvas.drawOval(rect, fill);
        canvas.drawOval(rect, stroke);
    }
  }

  /// Head geometry matched to the engine's, so the arrow the user positions is
  /// the arrow that gets written.
  void _paintArrow(Canvas canvas, Offset start, Offset end, Paint stroke) {
    canvas.drawLine(start, end, stroke);

    final double length = (end - start).distance;
    if (length < 1) return;

    final double head = math.min(stroke.strokeWidth * 4 + 4, length * 0.4);
    final double angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    const double spread = math.pi / 7;

    for (final double side in <double>[-1, 1]) {
      final double a = angle + math.pi + side * spread;
      canvas.drawLine(
        end,
        Offset(end.dx + head * math.cos(a), end.dy + head * math.sin(a)),
        stroke,
      );
    }
  }

  void _paintText(Canvas canvas, Size size, TextBoxElement element) {
    final Rect rect = _scaleRect(element.rect, size);

    // An empty box still needs an outline, or a user who taps to add text and
    // then looks away has nothing to tap back into.
    if (element.isEmpty) {
      canvas.drawRect(
        rect,
        Paint()
          ..color = Color(element.colour).withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      return;
    }

    TextPainter(
        text: TextSpan(
          text: element.text,
          style: TextStyle(
            color: Color(element.colour),
            fontSize: element.fontSize * size.height,
            fontWeight: element.isBold ? FontWeight.bold : FontWeight.normal,
            fontStyle: element.isItalic ? FontStyle.italic : FontStyle.normal,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout(maxWidth: rect.width)
      ..paint(canvas, rect.topLeft);
  }

  void _paintStamp(Canvas canvas, Size size, StampElement element) {
    final Rect rect = _scaleRect(element.rect, size);
    final ui.Image? image = stampImages[element.imagePath];

    if (image == null) {
      // Still decoding, or gone. A placeholder keeps the layout stable and
      // tells the user where the stamp is.
      canvas.drawRect(
        rect,
        Paint()
          ..color = handleColour.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      return;
    }

    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// The selection outline and its corner handles.
  void _paintSelection(Canvas canvas, Size size, PlacedElement element) {
    final Rect rect = _scaleRect(element.bounds, size).inflate(4);

    canvas.drawRect(
      rect,
      Paint()
        ..color = handleColour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final Paint handle = Paint()..color = handleColour;
    for (final Offset corner in <Offset>[
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawCircle(corner, 4, handle);
    }
  }

  Offset _scale(Offset point, Size size) =>
      Offset(point.dx * size.width, point.dy * size.height);

  Rect _scaleRect(Rect rect, Size size) => Rect.fromLTRB(
    rect.left * size.width,
    rect.top * size.height,
    rect.right * size.width,
    rect.bottom * size.height,
  );

  @override
  bool shouldRepaint(ElementPainter oldDelegate) =>
      oldDelegate.layer != layer ||
      oldDelegate.pageIndex != pageIndex ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.stampImages.length != stampImages.length;
}
