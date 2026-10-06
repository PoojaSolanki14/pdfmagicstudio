import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/annotations/domain/placed_element.dart';

InkElement ink(List<Offset> points, {double width = 0.004}) => InkElement(
  id: 'ink',
  pageIndex: 0,
  colour: 0xFF000000,
  points: points,
  strokeWidth: width,
);

ShapeElement shape(ShapeKind kind, Offset start, Offset end, {int? fill}) =>
    ShapeElement(
      id: 'shape',
      pageIndex: 0,
      colour: 0xFF000000,
      kind: kind,
      start: start,
      end: end,
      fillColour: fill,
    );

TextBoxElement textBox(String text, Rect rect) => TextBoxElement(
  id: 'text',
  pageIndex: 0,
  colour: 0xFF000000,
  text: text,
  rect: rect,
);

StampElement stamp(Rect rect) => StampElement(
  id: 'stamp',
  pageIndex: 0,
  imagePath: '/tmp/s.png',
  rect: rect,
);

void main() {
  group('ShapeKind', () {
    test('only rectangles and ellipses enclose an area', () {
      expect(ShapeKind.rectangle.isClosed, isTrue);
      expect(ShapeKind.ellipse.isClosed, isTrue);
      expect(ShapeKind.line.isClosed, isFalse);
      expect(ShapeKind.arrow.isClosed, isFalse);
    });
  });

  group('InkElement', () {
    test('bounds enclose every point, padded by the stroke', () {
      final InkElement stroke = ink(const <Offset>[
        Offset(0.2, 0.3),
        Offset(0.6, 0.1),
      ], width: 0.01);
      expect(stroke.bounds.left, closeTo(0.195, 1e-9));
      expect(stroke.bounds.top, closeTo(0.095, 1e-9));
      expect(stroke.bounds.right, closeTo(0.605, 1e-9));
      expect(stroke.bounds.bottom, closeTo(0.305, 1e-9));
    });

    test('a perfectly straight stroke still has area to hit-test', () {
      // Without the stroke-width padding this would be a zero-height rect and
      // impossible to tap.
      final InkElement flat = ink(const <Offset>[
        Offset(0.1, 0.5),
        Offset(0.9, 0.5),
      ]);
      expect(flat.bounds.height, greaterThan(0));
    });

    test('a single point is kept — it is a dot, not an empty stroke', () {
      final InkElement dot = ink(const <Offset>[Offset(0.5, 0.5)]);
      expect(dot.isEmpty, isFalse);
      expect(dot.bounds.width, greaterThan(0));
    });

    test('extending appends a clamped point', () {
      final InkElement extended = ink(const <Offset>[
        Offset(0.5, 0.5),
      ]).extendedTo(const Offset(1.4, -0.2));
      expect(extended.points.length, 2);
      expect(extended.points.last, const Offset(1, 0));
    });

    test('moving shifts every point by the same amount', () {
      final InkElement moved = ink(const <Offset>[
        Offset(0.2, 0.2),
        Offset(0.4, 0.4),
      ]).movedBy(const Offset(0.1, 0.1));
      expect(moved.points.first.dx, closeTo(0.3, 1e-9));
      expect(moved.points.last.dy, closeTo(0.5, 1e-9));
    });
  });

  group('ShapeElement', () {
    test('bounds work whichever way the drag went', () {
      final Rect forward = shape(
        ShapeKind.rectangle,
        const Offset(0.2, 0.2),
        const Offset(0.6, 0.5),
      ).bounds;
      final Rect backward = shape(
        ShapeKind.rectangle,
        const Offset(0.6, 0.5),
        const Offset(0.2, 0.2),
      ).bounds;
      expect(forward.left, closeTo(backward.left, 1e-9));
      expect(forward.width, closeTo(backward.width, 1e-9));
    });

    test('keeps the drag direction, which a rectangle would lose', () {
      // A line drawn right-to-left is not the same line as left-to-right;
      // storing two points rather than a rect preserves the arrowhead's end.
      final ShapeElement arrow = shape(
        ShapeKind.arrow,
        const Offset(0.8, 0.2),
        const Offset(0.2, 0.7),
      );
      expect(arrow.start.dx, greaterThan(arrow.end.dx));
    });

    test('moving carries both endpoints', () {
      final ShapeElement moved = shape(
        ShapeKind.line,
        const Offset(0.2, 0.2),
        const Offset(0.4, 0.4),
      ).movedBy(const Offset(0.1, 0));
      expect(moved.start.dx, closeTo(0.3, 1e-9));
      expect(moved.end.dx, closeTo(0.5, 1e-9));
    });

    test('clearFill removes a fill rather than keeping the old one', () {
      final ShapeElement filled = shape(
        ShapeKind.rectangle,
        Offset.zero,
        const Offset(0.5, 0.5),
        fill: 0x33FF0000,
      );
      expect(filled.copyWith(clearFill: true).fillColour, isNull);
    });
  });

  group('TextBoxElement', () {
    test('treats whitespace as empty', () {
      expect(
        textBox('   ', const Rect.fromLTWH(0, 0, 0.4, 0.1)).isEmpty,
        isTrue,
      );
      expect(
        textBox('hi', const Rect.fromLTWH(0, 0, 0.4, 0.1)).isEmpty,
        isFalse,
      );
    });

    test('describes itself by its first line', () {
      expect(
        textBox('Hello\nworld', const Rect.fromLTWH(0, 0, 0.4, 0.1)).describe,
        'Text: Hello',
      );
      expect(
        textBox('  ', const Rect.fromLTWH(0, 0, 0.4, 0.1)).describe,
        'Text box',
      );
    });
  });

  group('StampElement', () {
    test('resizing preserves the aspect ratio', () {
      // A stretched signature looks forged, so the handle scales rather than
      // reshapes.
      final StampElement resized = stamp(
        const Rect.fromLTWH(0.1, 0.1, 0.3, 0.12),
      ).scaledTo(0.5, 2.5);
      expect(resized.rect.width, closeTo(0.5, 1e-9));
      expect(resized.rect.height, closeTo(0.2, 1e-9));
      expect(resized.rect.left, closeTo(0.1, 1e-9));
    });

    test('resizing is clamped to something usable', () {
      final StampElement tiny = stamp(
        const Rect.fromLTWH(0, 0, 0.3, 0.12),
      ).scaledTo(0.001, 2.5);
      expect(tiny.rect.width, closeTo(0.05, 1e-9));
    });

    test('colour is a no-op — an image has none to change', () {
      final StampElement original = stamp(const Rect.fromLTWH(0, 0, 0.3, 0.1));
      expect(original.withColour(0xFFFF0000), same(original));
    });
  });

  group('geometry helpers', () {
    test('clampPoint keeps a point on the page', () {
      expect(
        PlacedElement.clampPoint(const Offset(1.5, -0.3)),
        const Offset(1, 0),
      );
      expect(
        PlacedElement.clampPoint(const Offset(0.4, 0.6)),
        const Offset(0.4, 0.6),
      );
    });

    test('nudge moves freely well inside the page', () {
      final Rect moved = PlacedElement.nudge(
        const Rect.fromLTWH(0.4, 0.4, 0.2, 0.2),
        const Offset(0.1, -0.1),
      );
      expect(moved.left, closeTo(0.5, 1e-9));
      expect(moved.top, closeTo(0.3, 1e-9));
    });

    test('nudge never lets an element leave the page entirely', () {
      final Rect pushed = PlacedElement.nudge(
        const Rect.fromLTWH(0.1, 0.1, 0.2, 0.2),
        const Offset(-5, -5),
      );
      // A sliver stays reachable rather than the element vanishing.
      expect(pushed.right, greaterThan(0));
      expect(pushed.bottom, greaterThan(0));
    });

    test('nudge preserves size — a drag must not resize', () {
      const Rect original = Rect.fromLTWH(0.1, 0.1, 0.25, 0.15);
      final Rect moved = PlacedElement.nudge(original, const Offset(9, 9));
      expect(moved.width, closeTo(original.width, 1e-9));
      expect(moved.height, closeTo(original.height, 1e-9));
    });
  });
}
