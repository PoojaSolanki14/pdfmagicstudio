import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// One rectangle to remove from one page.
///
/// Bounds are normalised 0–1 against the page *as displayed*, the same space
/// the drawing tools and the OCR text layer work in, so a box dragged over a
/// preview means the same thing at any zoom and on any page size.
@immutable
class RedactionArea extends Equatable {
  const RedactionArea({
    required this.id,
    required this.pageIndex,
    required this.bounds,
  });

  final String id;

  /// Zero-based.
  final int pageIndex;

  final Rect bounds;

  /// A box too small to have been meant. A tap that slips produces a
  /// one-pixel rectangle, and honouring it would flatten a page for nothing.
  bool get isUsable => bounds.width > 0.005 && bounds.height > 0.005;

  RedactionArea copyWith({Rect? bounds}) => RedactionArea(
    id: id,
    pageIndex: pageIndex,
    bounds: bounds ?? this.bounds,
  );

  @override
  List<Object?> get props => <Object?>[id, pageIndex, bounds];
}

/// Everything the user has marked for removal, across the document.
///
/// Flat rather than grouped by page: the canvas edits one page at a time but
/// the summary, the validation and the engine all want the whole set, and a
/// map-of-lists would need every one of them to remember to handle the missing
/// key.
@immutable
class RedactionPlan extends Equatable {
  const RedactionPlan(this.areas);

  static const RedactionPlan empty = RedactionPlan(<RedactionArea>[]);

  final List<RedactionArea> areas;

  bool get isEmpty => usable.isEmpty;

  bool get isNotEmpty => usable.isNotEmpty;

  /// The areas worth acting on, in the order they were drawn.
  List<RedactionArea> get usable =>
      areas.where((RedactionArea a) => a.isUsable).toList(growable: false);

  /// Pages that will have to be flattened, ascending. This is the set that
  /// decides how much of the document loses its text, so it is what the screen
  /// warns about.
  List<int> get pageIndices =>
      (usable.map((RedactionArea a) => a.pageIndex).toSet().toList()..sort())
          .toList(growable: false);

  List<RedactionArea> onPage(int pageIndex) => usable
      .where((RedactionArea a) => a.pageIndex == pageIndex)
      .toList(growable: false);

  RedactionPlan adding(RedactionArea area) =>
      RedactionPlan(<RedactionArea>[...areas, area]);

  RedactionPlan removing(String id) => RedactionPlan(
    areas.where((RedactionArea a) => a.id != id).toList(growable: false),
  );

  RedactionPlan replacing(RedactionArea area) => RedactionPlan(
    areas
        .map((RedactionArea a) => a.id == area.id ? area : a)
        .toList(growable: false),
  );

  RedactionPlan clearingPage(int pageIndex) => RedactionPlan(
    areas
        .where((RedactionArea a) => a.pageIndex != pageIndex)
        .toList(growable: false),
  );

  /// `"3 areas on 2 pages"` — the two numbers that matter, because one box on
  /// each of ten pages costs ten flattened pages and ten boxes on one costs one.
  String describe() {
    final int boxes = usable.length;
    final int pages = pageIndices.length;
    if (boxes == 0) return 'Nothing marked yet';
    return '$boxes ${boxes == 1 ? 'area' : 'areas'} on '
        '$pages ${pages == 1 ? 'page' : 'pages'}';
  }

  @override
  List<Object?> get props => <Object?>[areas];
}
