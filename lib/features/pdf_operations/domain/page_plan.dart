import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'page_selection.dart';

/// How far a page is turned, in quarter turns clockwise.
///
/// Stored as a count rather than an angle so that composing two rotations is
/// addition modulo four, and so the value is trivially serialisable.
enum PageTurn {
  none(0, 'Not rotated'),
  quarter(90, 'Rotated 90° right'),
  half(180, 'Rotated 180°'),
  threeQuarter(270, 'Rotated 90° left');

  const PageTurn(this.degrees, this.label);

  /// Clockwise degrees: 0, 90, 180 or 270.
  final int degrees;

  final String label;

  int get quarterTurns => degrees ~/ 90;

  static PageTurn fromQuarterTurns(int turns) =>
      PageTurn.values[((turns % 4) + 4) % 4];

  PageTurn get clockwise => fromQuarterTurns(quarterTurns + 1);

  PageTurn get anticlockwise => fromQuarterTurns(quarterTurns - 1);

  PageTurn get flipped => fromQuarterTurns(quarterTurns + 2);

  PageTurn compose(PageTurn other) =>
      fromQuarterTurns(quarterTurns + other.quarterTurns);

  /// True when the page's width and height swap under this rotation.
  bool get swapsAxes => this == quarter || this == threeQuarter;
}

/// One page of the output, and where it came from.
@immutable
class PlannedPage extends Equatable {
  const PlannedPage({required this.sourceIndex, this.turn = PageTurn.none});

  /// Zero-based index into the *source* document.
  final int sourceIndex;

  /// Rotation to apply on top of whatever the source page already carries.
  final PageTurn turn;

  /// One-based page number in the source, for display.
  int get sourcePage => sourceIndex + 1;

  PlannedPage rotatedClockwise() => copyWith(turn: turn.clockwise);

  PlannedPage rotatedAnticlockwise() => copyWith(turn: turn.anticlockwise);

  PlannedPage copyWith({int? sourceIndex, PageTurn? turn}) => PlannedPage(
    sourceIndex: sourceIndex ?? this.sourceIndex,
    turn: turn ?? this.turn,
  );

  @override
  List<Object?> get props => <Object?>[sourceIndex, turn];
}

/// The complete description of what the output document should contain.
///
/// Organise, delete, extract and rotate are all the same operation seen from
/// different angles, so they all reduce to a plan: an ordered list of source
/// pages, each with a rotation. Building one type that every page-level tool
/// produces means the engine has one code path to get right instead of four.
///
/// The plan also records enough for the engine to pick its strategy. See
/// [preservesSourceOrder] — a plan that only drops pages and never reorders
/// them can be applied by editing the loaded document in place, which keeps
/// annotations, links and form fields intact. Anything else has to rebuild the
/// document page by page, which does not.
@immutable
class PagePlan extends Equatable {
  const PagePlan(this.pages);

  /// The identity plan for a document of [pageCount] pages.
  factory PagePlan.identity(int pageCount) => PagePlan(
    List<PlannedPage>.unmodifiable(<PlannedPage>[
      for (int i = 0; i < pageCount; i++) PlannedPage(sourceIndex: i),
    ]),
  );

  /// Keeps only [selection], in ascending source order.
  factory PagePlan.keeping(PageSelection selection, {required int pageCount}) =>
      PagePlan(
        List<PlannedPage>.unmodifiable(<PlannedPage>[
          for (final int index in selection.clampTo(pageCount).toIndices())
            PlannedPage(sourceIndex: index),
        ]),
      );

  /// Drops [selection], keeping everything else in ascending source order.
  factory PagePlan.dropping(
    PageSelection selection, {
    required int pageCount,
  }) => PagePlan.keeping(
    selection.clampTo(pageCount).complementWithin(pageCount),
    pageCount: pageCount,
  );

  static const PagePlan empty = PagePlan(<PlannedPage>[]);

  final List<PlannedPage> pages;

  int get length => pages.length;

  bool get isEmpty => pages.isEmpty;

  bool get isNotEmpty => pages.isNotEmpty;

  /// Source indices that survive, deduplicated.
  Set<int> get keptIndices =>
      pages.map((PlannedPage p) => p.sourceIndex).toSet();

  bool get hasRotations =>
      pages.any((PlannedPage p) => p.turn != PageTurn.none);

  /// True when no page appears more than once.
  bool get hasNoDuplicates => keptIndices.length == pages.length;

  /// True when the kept pages appear in ascending source order.
  ///
  /// This, plus [hasNoDuplicates] and no rotations, is exactly the condition
  /// under which the engine can prune the loaded document instead of rebuilding
  /// it — the lossless path.
  bool get preservesSourceOrder {
    for (int i = 1; i < pages.length; i++) {
      if (pages[i].sourceIndex <= pages[i - 1].sourceIndex) return false;
    }
    return true;
  }

  /// Whether this plan can be applied without copying page content, which is
  /// what preserves annotations, links, outlines and form fields.
  bool get isLossless => hasNoDuplicates && preservesSourceOrder;

  /// True when applying this plan to a [pageCount]-page document changes
  /// nothing, so the tool can refuse to produce a pointless duplicate.
  bool isNoOpFor(int pageCount) =>
      !hasRotations &&
      pages.length == pageCount &&
      preservesSourceOrder &&
      hasNoDuplicates;

  PagePlan removingAt(int position) => PagePlan(
    List<PlannedPage>.unmodifiable(<PlannedPage>[...pages]..removeAt(position)),
  );

  PagePlan duplicatingAt(int position) => PagePlan(
    List<PlannedPage>.unmodifiable(
      <PlannedPage>[...pages]..insert(position + 1, pages[position]),
    ),
  );

  /// Moves the page at [from] so that it occupies index [to].
  ///
  /// Plain "put it here" semantics, deliberately *not* the convention
  /// `ReorderableListView.onReorder` uses (where the target index is measured
  /// before the item is removed). The grid this serves reports the index of the
  /// tile the page was dropped on, and translating between the two conventions
  /// at each call site is how a reorder ends up one position out.
  PagePlan moving(int from, int to) {
    if (from == to) return this;
    final List<PlannedPage> next = <PlannedPage>[...pages];
    final PlannedPage moved = next.removeAt(from);
    next.insert(to.clamp(0, next.length), moved);
    return PagePlan(List<PlannedPage>.unmodifiable(next));
  }

  PagePlan rotatingAt(int position, {required bool clockwise}) {
    final List<PlannedPage> next = <PlannedPage>[...pages];
    next[position] = clockwise
        ? next[position].rotatedClockwise()
        : next[position].rotatedAnticlockwise();
    return PagePlan(List<PlannedPage>.unmodifiable(next));
  }

  /// Applies [turn] on top of the current rotation of every position in
  /// [positions]. An empty set rotates the whole document.
  PagePlan rotatingAll(PageTurn turn, {Set<int>? positions}) => PagePlan(
    List<PlannedPage>.unmodifiable(<PlannedPage>[
      for (int i = 0; i < pages.length; i++)
        if (positions == null || positions.isEmpty || positions.contains(i))
          pages[i].copyWith(turn: pages[i].turn.compose(turn))
        else
          pages[i],
    ]),
  );

  PagePlan removingPositions(Set<int> positions) => PagePlan(
    List<PlannedPage>.unmodifiable(<PlannedPage>[
      for (int i = 0; i < pages.length; i++)
        if (!positions.contains(i)) pages[i],
    ]),
  );

  /// Restores ascending source order, discarding any manual arrangement.
  PagePlan sortedBySource() => PagePlan(
    List<PlannedPage>.unmodifiable(
      <PlannedPage>[...pages]..sort(
        (PlannedPage a, PlannedPage b) =>
            a.sourceIndex.compareTo(b.sourceIndex),
      ),
    ),
  );

  PagePlan reversed() =>
      PagePlan(List<PlannedPage>.unmodifiable(pages.reversed.toList()));

  /// The plan as it must cross an isolate boundary: two parallel integer lists.
  ///
  /// `PlannedPage` is immutable and would in fact send fine, but keeping the
  /// wire format primitive means the engine's entry points depend on nothing
  /// but `dart:core`, which is what lets them stay top-level functions.
  List<int> get sourceIndices =>
      pages.map((PlannedPage p) => p.sourceIndex).toList(growable: false);

  List<int> get quarterTurns =>
      pages.map((PlannedPage p) => p.turn.quarterTurns).toList(growable: false);

  @override
  List<Object?> get props => <Object?>[pages];
}
