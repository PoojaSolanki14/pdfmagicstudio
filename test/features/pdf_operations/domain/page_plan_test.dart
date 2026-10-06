import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_plan.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_selection.dart';

/// The plan's source indices, which is what actually crosses to the engine.
List<int> indicesOf(PagePlan plan) => plan.sourceIndices;

void main() {
  group('PageTurn', () {
    test('composes as addition modulo four', () {
      expect(PageTurn.quarter.compose(PageTurn.quarter), PageTurn.half);
      expect(PageTurn.half.compose(PageTurn.half), PageTurn.none);
      expect(PageTurn.threeQuarter.compose(PageTurn.quarter), PageTurn.none);
    });

    test('wraps in both directions', () {
      expect(PageTurn.none.anticlockwise, PageTurn.threeQuarter);
      expect(PageTurn.threeQuarter.clockwise, PageTurn.none);
      expect(PageTurn.fromQuarterTurns(-1), PageTurn.threeQuarter);
      expect(PageTurn.fromQuarterTurns(5), PageTurn.quarter);
    });

    test('knows which rotations swap width and height', () {
      expect(PageTurn.quarter.swapsAxes, isTrue);
      expect(PageTurn.threeQuarter.swapsAxes, isTrue);
      expect(PageTurn.half.swapsAxes, isFalse);
      expect(PageTurn.none.swapsAxes, isFalse);
    });
  });

  group('PagePlan construction', () {
    test('identity keeps every page in order, unrotated', () {
      final PagePlan plan = PagePlan.identity(4);
      expect(indicesOf(plan), <int>[0, 1, 2, 3]);
      expect(plan.hasRotations, isFalse);
      expect(plan.isNoOpFor(4), isTrue);
    });

    test('keeping retains only the selection', () {
      final PagePlan plan = PagePlan.keeping(
        PageSelection.ofPages(const <int>[1, 4]),
        pageCount: 6,
      );
      expect(indicesOf(plan), <int>[0, 3]);
    });

    test('dropping retains everything else', () {
      final PagePlan plan = PagePlan.dropping(
        PageSelection.ofPages(const <int>[1, 4]),
        pageCount: 6,
      );
      expect(indicesOf(plan), <int>[1, 2, 4, 5]);
    });

    test('keeping and dropping partition the document', () {
      final PageSelection selection = PageSelection.ofPages(const <int>[
        2,
        3,
        6,
      ]);
      final PagePlan kept = PagePlan.keeping(selection, pageCount: 8);
      final PagePlan dropped = PagePlan.dropping(selection, pageCount: 8);
      expect(kept.length + dropped.length, 8);
      expect(
        <int>{...indicesOf(kept), ...indicesOf(dropped)}.length,
        8,
        reason: 'the two halves must not overlap',
      );
    });

    test('a selection beyond the document is clamped, not an error', () {
      final PagePlan plan = PagePlan.keeping(
        PageSelection.ofPages(const <int>[1, 99]),
        pageCount: 3,
      );
      expect(indicesOf(plan), <int>[0]);
    });
  });

  group('PagePlan strategy detection', () {
    // This is the branch that decides whether the engine can prune the loaded
    // document — preserving annotations — or has to rebuild it.

    test('a subsequence in source order is lossless', () {
      expect(
        PagePlan.keeping(
          PageSelection.ofPages(const <int>[1, 3, 5]),
          pageCount: 6,
        ).isLossless,
        isTrue,
      );
    });

    test('a reorder is not lossless', () {
      final PagePlan plan = PagePlan.identity(3).moving(2, 0);
      expect(indicesOf(plan), <int>[2, 0, 1]);
      expect(plan.isLossless, isFalse);
    });

    test('a duplicate is not lossless', () {
      final PagePlan plan = PagePlan.identity(3).duplicatingAt(1);
      expect(indicesOf(plan), <int>[0, 1, 1, 2]);
      expect(plan.hasNoDuplicates, isFalse);
      expect(plan.isLossless, isFalse);
    });

    test('rotation alone keeps the lossless path', () {
      // Rotation is applied as /Rotate on the pruned document, so rotating does
      // not by itself force a rebuild.
      final PagePlan plan = PagePlan.identity(3).rotatingAll(PageTurn.quarter);
      expect(plan.isLossless, isTrue);
      expect(plan.hasRotations, isTrue);
    });
  });

  group('PagePlan editing', () {
    test('moving places the page at the target index', () {
      // Plain "put it here" semantics, not ReorderableListView's convention.
      expect(indicesOf(PagePlan.identity(4).moving(0, 2)), <int>[1, 2, 0, 3]);
      expect(indicesOf(PagePlan.identity(4).moving(3, 1)), <int>[0, 3, 1, 2]);
      expect(indicesOf(PagePlan.identity(4).moving(1, 1)), <int>[0, 1, 2, 3]);
    });

    test('moving is reversible', () {
      final PagePlan original = PagePlan.identity(5);
      expect(original.moving(0, 3).moving(3, 0), original);
    });

    test('removingAt drops one position, not one source page', () {
      final PagePlan plan = PagePlan.identity(3).duplicatingAt(0).removingAt(0);
      expect(indicesOf(plan), <int>[0, 1, 2]);
    });

    test('removingPositions drops several at once', () {
      final PagePlan plan = PagePlan.identity(5).removingPositions(<int>{1, 3});
      expect(indicesOf(plan), <int>[0, 2, 4]);
    });

    test('rotatingAt turns one page and leaves the rest', () {
      final PagePlan plan = PagePlan.identity(3).rotatingAt(1, clockwise: true);
      expect(plan.pages[0].turn, PageTurn.none);
      expect(plan.pages[1].turn, PageTurn.quarter);
      expect(plan.pages[2].turn, PageTurn.none);
    });

    test('rotating a page four times returns it to square', () {
      PagePlan plan = PagePlan.identity(1);
      for (int i = 0; i < 4; i++) {
        plan = plan.rotatingAt(0, clockwise: true);
      }
      expect(plan.pages.single.turn, PageTurn.none);
      expect(plan.hasRotations, isFalse);
    });

    test('rotatingAll with positions touches only those', () {
      final PagePlan plan = PagePlan.identity(
        3,
      ).rotatingAll(PageTurn.half, positions: <int>{0, 2});
      expect(plan.pages[0].turn, PageTurn.half);
      expect(plan.pages[1].turn, PageTurn.none);
      expect(plan.pages[2].turn, PageTurn.half);
    });

    test('rotatingAll composes with an existing rotation', () {
      final PagePlan plan = PagePlan.identity(
        1,
      ).rotatingAll(PageTurn.quarter).rotatingAll(PageTurn.quarter);
      expect(plan.pages.single.turn, PageTurn.half);
    });

    test('reversed flips the order', () {
      expect(indicesOf(PagePlan.identity(3).reversed()), <int>[2, 1, 0]);
    });

    test('sortedBySource undoes an arrangement', () {
      final PagePlan shuffled = PagePlan.identity(4).moving(3, 0).moving(3, 1);
      expect(indicesOf(shuffled.sortedBySource()), <int>[0, 1, 2, 3]);
    });
  });

  group('PagePlan no-op detection', () {
    test('the identity plan is a no-op', () {
      expect(PagePlan.identity(5).isNoOpFor(5), isTrue);
    });

    test('a rotation is not a no-op even with every page kept', () {
      expect(
        PagePlan.identity(5).rotatingAll(PageTurn.quarter).isNoOpFor(5),
        isFalse,
      );
    });

    test('a reorder of the same pages is not a no-op', () {
      expect(PagePlan.identity(5).moving(0, 4).isNoOpFor(5), isFalse);
    });

    test('dropping a page is not a no-op', () {
      expect(PagePlan.identity(5).removingAt(0).isNoOpFor(5), isFalse);
    });
  });

  group('wire format', () {
    test('parallel index and turn lists stay aligned', () {
      final PagePlan plan = PagePlan.identity(
        3,
      ).rotatingAt(1, clockwise: true).moving(2, 0);

      expect(plan.sourceIndices.length, plan.quarterTurns.length);
      expect(plan.sourceIndices, <int>[2, 0, 1]);
      expect(plan.quarterTurns, <int>[0, 0, 1]);
    });
  });
}
