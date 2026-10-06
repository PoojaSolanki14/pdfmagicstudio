import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/pdf_operation.dart';

/// A draggable crop rectangle over a page preview.
///
/// The rectangle is stored as [CropInsets] — fractions of the page, not pixels
/// — so the same crop applies to every page regardless of its size, and so the
/// preview's own dimensions never leak into the value the engine receives.
///
/// Handles are 44 logical pixels of touch target around an 18-pixel visual
/// corner. Anything smaller is unusable with a thumb, and the mismatch between
/// what is drawn and what responds is deliberate.
class CropCanvas extends StatefulWidget {
  const CropCanvas({
    required this.insets,
    required this.onChanged,
    required this.child,
    super.key,
  });

  final CropInsets insets;
  final ValueChanged<CropInsets> onChanged;

  /// The page preview the rectangle is drawn over.
  final Widget child;

  @override
  State<CropCanvas> createState() => _CropCanvasState();
}

class _CropCanvasState extends State<CropCanvas> {
  static const double _handleTouchSize = 44;
  static const double _handleVisualSize = 18;

  /// The smallest fraction of the page a crop may leave, matching
  /// [CropInsets.isValid] so the gesture cannot produce a rejected value.
  static const double _minExtent = 0.08;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.biggest;
        final Rect rect = _rectFor(size);

        return Stack(
          children: <Widget>[
            Positioned.fill(child: widget.child),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CropOverlayPainter(
                    rect: rect,
                    scrim: context.colors.scrim.withValues(alpha: 0.55),
                    line: context.colors.primary,
                  ),
                ),
              ),
            ),
            // The body of the rectangle pans the whole crop.
            Positioned.fromRect(
              rect: rect,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (DragUpdateDetails details) =>
                    _pan(details.delta, size),
              ),
            ),
            for (final _Corner corner in _Corner.values)
              _buildHandle(corner, rect, size),
          ],
        );
      },
    );
  }

  Widget _buildHandle(_Corner corner, Rect rect, Size size) {
    final Offset centre = switch (corner) {
      _Corner.topLeft => rect.topLeft,
      _Corner.topRight => rect.topRight,
      _Corner.bottomLeft => rect.bottomLeft,
      _Corner.bottomRight => rect.bottomRight,
    };

    return Positioned(
      left: centre.dx - _handleTouchSize / 2,
      top: centre.dy - _handleTouchSize / 2,
      width: _handleTouchSize,
      height: _handleTouchSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (DragUpdateDetails details) =>
            _dragCorner(corner, details.delta, size),
        child: Center(
          child: Container(
            width: _handleVisualSize,
            height: _handleVisualSize,
            decoration: BoxDecoration(
              color: context.colors.primary,
              borderRadius: AppRadii.rXs,
              border: Border.all(color: context.colors.onPrimary, width: 2),
            ),
          ),
        ),
      ),
    );
  }

  Rect _rectFor(Size size) => Rect.fromLTRB(
    widget.insets.left * size.width,
    widget.insets.top * size.height,
    (1 - widget.insets.right) * size.width,
    (1 - widget.insets.bottom) * size.height,
  );

  /// Moves the whole rectangle, stopping at the page edges rather than
  /// shrinking — a pan should never change the crop's size.
  void _pan(Offset delta, Size size) {
    final CropInsets current = widget.insets;
    final double dx = delta.dx / size.width;
    final double dy = delta.dy / size.height;

    final double maxDx = current.right;
    final double minDx = -current.left;
    final double maxDy = current.bottom;
    final double minDy = -current.top;

    final double clampedX = dx.clamp(minDx, maxDx);
    final double clampedY = dy.clamp(minDy, maxDy);

    widget.onChanged(
      CropInsets(
        left: current.left + clampedX,
        right: current.right - clampedX,
        top: current.top + clampedY,
        bottom: current.bottom - clampedY,
      ),
    );
  }

  void _dragCorner(_Corner corner, Offset delta, Size size) {
    final CropInsets c = widget.insets;
    final double dx = delta.dx / size.width;
    final double dy = delta.dy / size.height;

    double left = c.left;
    double top = c.top;
    double right = c.right;
    double bottom = c.bottom;

    switch (corner) {
      case _Corner.topLeft:
        left += dx;
        top += dy;
      case _Corner.topRight:
        right -= dx;
        top += dy;
      case _Corner.bottomLeft:
        left += dx;
        bottom -= dy;
      case _Corner.bottomRight:
        right -= dx;
        bottom -= dy;
    }

    widget.onChanged(
      CropInsets(
        left: _clampInset(left, opposite: right),
        top: _clampInset(top, opposite: bottom),
        right: _clampInset(right, opposite: left),
        bottom: _clampInset(bottom, opposite: top),
      ),
    );
  }

  /// Keeps an inset inside the page and leaves at least [_minExtent] between it
  /// and the inset on the other side.
  static double _clampInset(double value, {required double opposite}) =>
      value.clamp(0.0, math.max(0.0, 1 - opposite - _minExtent));
}

enum _Corner { topLeft, topRight, bottomLeft, bottomRight }

/// Dims everything outside the crop and draws a rule-of-thirds grid inside it.
class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({
    required this.rect,
    required this.scrim,
    required this.line,
  });

  final Rect rect;
  final Color scrim;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    // The scrim is the whole canvas minus the crop, drawn as one even-odd path
    // so there is no seam where two rectangles would meet.
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(rect);
    canvas.drawPath(path, Paint()..color = scrim);

    final Paint border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = line;
    canvas.drawRect(rect, border);

    final Paint guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = line.withValues(alpha: 0.45);

    for (int i = 1; i < 3; i++) {
      final double x = rect.left + rect.width * i / 3;
      final double y = rect.top + rect.height * i / 3;
      canvas
        ..drawLine(Offset(x, rect.top), Offset(x, rect.bottom), guide)
        ..drawLine(Offset(rect.left, y), Offset(rect.right, y), guide);
    }
  }

  @override
  bool shouldRepaint(_CropOverlayPainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.scrim != scrim ||
      oldDelegate.line != line;
}
