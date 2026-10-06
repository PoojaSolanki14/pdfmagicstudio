import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Something the user has drawn or placed on a page.
///
/// Ink, shapes, text boxes and signature stamps are four different things to
/// draw and one thing to *manage*: each belongs to a page, occupies a
/// rectangle, can be moved, and gets written into the PDF at save time. Modelling
/// them as one sealed family means the editor has one selection model, one undo
/// stack and one hit test, and the engine has one loop.
///
/// All geometry is normalised 0–1 against the page as displayed. The editor
/// works in whatever pixel size the preview happens to be and the engine works
/// in points; neither number belongs in the model.
@immutable
sealed class PlacedElement extends Equatable {
  const PlacedElement({
    required this.id,
    required this.pageIndex,
    required this.colour,
  });

  /// Stable for the lifetime of the edit, so a moved element keeps its
  /// identity through a reorder or an undo.
  final String id;

  final int pageIndex;

  /// ARGB. Stored as an int rather than a `Color` so the value crosses an
  /// isolate boundary without depending on how `Color` happens to be laid out.
  final int colour;

  /// The rectangle the element occupies, normalised 0–1. Drives selection
  /// handles, hit testing and the engine's placement.
  Rect get bounds;

  /// A short description for the undo affordance and for accessibility.
  String get describe;

  /// Returns this element shifted by [delta] in normalised units, clamped so
  /// it cannot be dragged entirely off the page.
  PlacedElement movedBy(Offset delta);

  PlacedElement withColour(int argb);

  /// Keeps a normalised point on the page.
  static Offset clampPoint(Offset point) =>
      Offset(point.dx.clamp(0.0, 1.0), point.dy.clamp(0.0, 1.0));

  /// Shifts [rect] by [delta] without letting it leave the page entirely.
  ///
  /// Fully clamping the rectangle inside the page would squash an element
  /// dragged against an edge; allowing it to leave completely would lose it.
  /// Keeping a sliver visible is the behaviour every canvas editor settles on.
  static Rect nudge(Rect rect, Offset delta) {
    const double keepVisible = 0.05;
    final double dx = delta.dx.clamp(
      -(rect.right - keepVisible),
      1 - keepVisible - rect.left,
    );
    final double dy = delta.dy.clamp(
      -(rect.bottom - keepVisible),
      1 - keepVisible - rect.top,
    );
    return rect.shift(Offset(dx, dy));
  }

  @override
  List<Object?> get props => <Object?>[id, pageIndex, colour];
}

/// A freehand stroke.
final class InkElement extends PlacedElement {
  const InkElement({
    required super.id,
    required super.pageIndex,
    required super.colour,
    required this.points,
    this.strokeWidth = 0.004,
  });

  /// Normalised points in draw order. A stroke of one point is a dot, which is
  /// a real thing a user can draw and must not be discarded.
  final List<Offset> points;

  /// Normalised against the page width, so a stroke keeps its visual weight
  /// whatever size the page is rendered at.
  final double strokeWidth;

  bool get isEmpty => points.isEmpty;

  @override
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    double left = points.first.dx;
    double right = points.first.dx;
    double top = points.first.dy;
    double bottom = points.first.dy;

    for (final Offset point in points) {
      if (point.dx < left) left = point.dx;
      if (point.dx > right) right = point.dx;
      if (point.dy < top) top = point.dy;
      if (point.dy > bottom) bottom = point.dy;
    }

    // A perfectly straight stroke has zero extent on one axis, which would make
    // it impossible to hit-test or select. The stroke's own width is the
    // natural minimum.
    final double pad = strokeWidth / 2;
    return Rect.fromLTRB(left - pad, top - pad, right + pad, bottom + pad);
  }

  @override
  String get describe => 'Drawing';

  @override
  InkElement movedBy(Offset delta) {
    final Rect moved = PlacedElement.nudge(bounds, delta);
    final Offset applied = moved.topLeft - bounds.topLeft;
    return InkElement(
      id: id,
      pageIndex: pageIndex,
      colour: colour,
      strokeWidth: strokeWidth,
      points: points.map((Offset p) => p + applied).toList(growable: false),
    );
  }

  @override
  InkElement withColour(int argb) => InkElement(
    id: id,
    pageIndex: pageIndex,
    colour: argb,
    points: points,
    strokeWidth: strokeWidth,
  );

  InkElement extendedTo(Offset point) => InkElement(
    id: id,
    pageIndex: pageIndex,
    colour: colour,
    strokeWidth: strokeWidth,
    points: <Offset>[...points, PlacedElement.clampPoint(point)],
  );

  @override
  List<Object?> get props => <Object?>[...super.props, points, strokeWidth];
}

/// The geometric primitives the draw tool offers.
enum ShapeKind {
  line('Line'),
  arrow('Arrow'),
  rectangle('Rectangle'),
  ellipse('Ellipse');

  const ShapeKind(this.label);

  final String label;

  /// True when the shape encloses an area and can therefore be filled.
  bool get isClosed => this == rectangle || this == ellipse;
}

/// A line, arrow, rectangle or ellipse defined by two dragged corners.
final class ShapeElement extends PlacedElement {
  const ShapeElement({
    required super.id,
    required super.pageIndex,
    required super.colour,
    required this.kind,
    required this.start,
    required this.end,
    this.strokeWidth = 0.004,
    this.fillColour,
  });

  final ShapeKind kind;

  /// Where the drag began and ended. Kept as two points rather than a
  /// rectangle because a line from top-right to bottom-left is not the same
  /// as one from top-left to bottom-right, and a rectangle would lose that.
  final Offset start;
  final Offset end;

  final double strokeWidth;

  /// ARGB fill, or null for an outline. Only meaningful when [kind] is closed.
  final int? fillColour;

  @override
  Rect get bounds {
    final double pad = strokeWidth / 2;
    return Rect.fromPoints(start, end).inflate(pad);
  }

  @override
  String get describe => kind.label;

  @override
  ShapeElement movedBy(Offset delta) {
    final Rect moved = PlacedElement.nudge(bounds, delta);
    final Offset applied = moved.topLeft - bounds.topLeft;
    return copyWith(start: start + applied, end: end + applied);
  }

  @override
  ShapeElement withColour(int argb) => copyWith(colour: argb);

  ShapeElement copyWith({
    int? colour,
    ShapeKind? kind,
    Offset? start,
    Offset? end,
    double? strokeWidth,
    int? fillColour,
    bool clearFill = false,
  }) => ShapeElement(
    id: id,
    pageIndex: pageIndex,
    colour: colour ?? this.colour,
    kind: kind ?? this.kind,
    start: start ?? this.start,
    end: end ?? this.end,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    fillColour: clearFill ? null : (fillColour ?? this.fillColour),
  );

  @override
  List<Object?> get props => <Object?>[
    ...super.props,
    kind,
    start,
    end,
    strokeWidth,
    fillColour,
  ];
}

/// A box of typed text placed on the page.
final class TextBoxElement extends PlacedElement {
  const TextBoxElement({
    required super.id,
    required super.pageIndex,
    required super.colour,
    required this.text,
    required this.rect,
    this.fontSize = 0.02,
    this.isBold = false,
    this.isItalic = false,
  });

  final String text;

  /// Normalised. The height grows as the user types; the width is theirs.
  final Rect rect;

  /// Normalised against the page *height*, so text keeps its size relative to
  /// the page rather than to whatever the preview happens to be.
  final double fontSize;

  final bool isBold;
  final bool isItalic;

  bool get isEmpty => text.trim().isEmpty;

  @override
  Rect get bounds => rect;

  @override
  String get describe => text.trim().isEmpty
      ? 'Text box'
      : 'Text: ${text.trim().split('\n').first}';

  @override
  TextBoxElement movedBy(Offset delta) =>
      copyWith(rect: PlacedElement.nudge(rect, delta));

  @override
  TextBoxElement withColour(int argb) => copyWith(colour: argb);

  TextBoxElement copyWith({
    int? colour,
    String? text,
    Rect? rect,
    double? fontSize,
    bool? isBold,
    bool? isItalic,
  }) => TextBoxElement(
    id: id,
    pageIndex: pageIndex,
    colour: colour ?? this.colour,
    text: text ?? this.text,
    rect: rect ?? this.rect,
    fontSize: fontSize ?? this.fontSize,
    isBold: isBold ?? this.isBold,
    isItalic: isItalic ?? this.isItalic,
  );

  @override
  List<Object?> get props => <Object?>[
    ...super.props,
    text,
    rect,
    fontSize,
    isBold,
    isItalic,
  ];
}

/// An image stamped onto the page — in this phase, a signature.
final class StampElement extends PlacedElement {
  const StampElement({
    required super.id,
    required super.pageIndex,
    required this.imagePath,
    required this.rect,
    super.colour = 0xFF000000,
    this.label = 'Signature',
  });

  /// A PNG on disk. Signatures are transparent, so the format matters.
  final String imagePath;

  final Rect rect;
  final String label;

  @override
  Rect get bounds => rect;

  @override
  String get describe => label;

  @override
  StampElement movedBy(Offset delta) =>
      copyWith(rect: PlacedElement.nudge(rect, delta));

  /// Colour has no meaning for an image, so this is a no-op rather than a
  /// silent corruption of the stamp.
  @override
  StampElement withColour(int argb) => this;

  StampElement copyWith({Rect? rect, String? label}) => StampElement(
    id: id,
    pageIndex: pageIndex,
    imagePath: imagePath,
    rect: rect ?? this.rect,
    colour: colour,
    label: label ?? this.label,
  );

  /// Resizes about the top-left corner, preserving the aspect ratio.
  ///
  /// A stretched signature looks forged, so the handle scales rather than
  /// reshapes.
  StampElement scaledTo(double width, double aspectRatio) {
    final double clampedWidth = width.clamp(0.05, 1.0);
    return copyWith(
      rect: Rect.fromLTWH(
        rect.left,
        rect.top,
        clampedWidth,
        clampedWidth / (aspectRatio <= 0 ? 1 : aspectRatio),
      ),
    );
  }

  @override
  List<Object?> get props => <Object?>[...super.props, imagePath, rect, label];
}
