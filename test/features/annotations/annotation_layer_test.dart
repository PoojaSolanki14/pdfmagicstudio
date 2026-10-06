import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/annotations/domain/annotation_layer.dart';
import 'package:pdf_magic_studio/features/annotations/domain/placed_element.dart';

InkElement mark(String id, {int page = 0, Rect? at}) {
  final Rect rect = at ?? const Rect.fromLTWH(0.2, 0.2, 0.2, 0.2);
  return InkElement(
    id: id,
    pageIndex: page,
    colour: 0xFF000000,
    // A rectangle traced as a stroke, so bounds land where the test expects.
    points: <Offset>[rect.topLeft, rect.bottomRight],
    strokeWidth: 0.0001,
  );
}

List<String> idsOf(AnnotationLayer layer) =>
    layer.elements.map((PlacedElement e) => e.id).toList();

void main() {
  group('AnnotationLayer', () {
    test('adds in paint order', () {
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('a'))
          .adding(mark('b'));
      expect(idsOf(layer), <String>['a', 'b']);
    });

    test('groups by page without storing a map', () {
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('a'))
          .adding(mark('b', page: 2))
          .adding(mark('c'));

      expect(idsOf(AnnotationLayer(elements: layer.onPage(0))), <String>[
        'a',
        'c',
      ]);
      expect(layer.onPage(2).single.id, 'b');
      expect(layer.onPage(9), isEmpty);
    });

    test('reports which pages carry marks, ascending', () {
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('a', page: 3))
          .adding(mark('b'))
          .adding(mark('c', page: 3));
      expect(layer.touchedPages, <int>[0, 3]);
    });

    test('replacing keeps the element in place in the stack', () {
      // An element that jumped to the front when nudged would reorder itself
      // over its neighbours as the user adjusted it.
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('a'))
          .adding(mark('b'))
          .adding(mark('c'));

      final AnnotationLayer moved = layer.replacing(
        (layer.byId('a')! as InkElement).movedBy(const Offset(0.1, 0)),
      );
      expect(idsOf(moved), <String>['a', 'b', 'c']);
    });

    test('removing and clearing a page', () {
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('a'))
          .adding(mark('b', page: 1));

      expect(idsOf(layer.removing('a')), <String>['b']);
      expect(idsOf(layer.clearingPage(1)), <String>['a']);
      expect(idsOf(layer.removing('missing')), <String>['a', 'b']);
    });

    test('hit test returns the topmost element at the point', () {
      // Both cover the same spot; the one drawn last is the one a tap means.
      const Rect overlap = Rect.fromLTWH(0.3, 0.3, 0.2, 0.2);
      final AnnotationLayer layer = AnnotationLayer.empty
          .adding(mark('under', at: overlap))
          .adding(mark('over', at: overlap));

      expect(layer.hitTest(0, const Offset(0.4, 0.4))?.id, 'over');
    });

    test('hit test ignores other pages and empty space', () {
      final AnnotationLayer layer = AnnotationLayer.empty.adding(
        mark('a', at: const Rect.fromLTWH(0.1, 0.1, 0.1, 0.1)),
      );
      expect(layer.hitTest(1, const Offset(0.15, 0.15)), isNull);
      expect(layer.hitTest(0, const Offset(0.9, 0.9)), isNull);
    });
  });

  group('AnnotationSession history', () {
    test('starts with nothing to undo', () {
      expect(AnnotationSession.empty.canUndo, isFalse);
      expect(AnnotationSession.empty.hasChanges, isFalse);
    });

    test('commit records the previous layer and undo restores it', () {
      final AnnotationSession first = AnnotationSession.empty.commit(
        AnnotationLayer.empty.adding(mark('a')),
      );
      final AnnotationSession second = first.commit(
        first.layer.adding(mark('b')),
      );

      expect(idsOf(second.layer), <String>['a', 'b']);
      expect(idsOf(second.undo().layer), <String>['a']);
      expect(second.undo().undo().layer.isEmpty, isTrue);
    });

    test('undo on an empty history is a no-op, not an error', () {
      expect(AnnotationSession.empty.undo(), AnnotationSession.empty);
    });

    test('amend changes the layer without recording history', () {
      // A drag emits a change per frame. Recording each would mean sixty taps
      // to undo one gesture.
      final AnnotationSession committed = AnnotationSession.empty.commit(
        AnnotationLayer.empty.adding(mark('a')),
      );
      final int before = committed.history.length;

      AnnotationSession dragging = committed;
      for (int i = 0; i < 20; i++) {
        dragging = dragging.amend(
          dragging.layer.replacing(
            (dragging.layer.byId('a')! as InkElement).movedBy(
              const Offset(0.01, 0),
            ),
          ),
        );
      }

      expect(dragging.history.length, before);
      // One undo reverses the whole gesture.
      expect(dragging.undo().layer.isEmpty, isTrue);
    });

    test('commit selects what was added', () {
      final InkElement added = mark('a');
      final AnnotationSession session = AnnotationSession.empty.commit(
        AnnotationLayer.empty.adding(added),
        select: added.id,
      );
      expect(session.selectedId, 'a');
      expect(session.selected?.id, 'a');
    });

    test('selection survives an amend but is dropped by an undo', () {
      final AnnotationSession session = AnnotationSession.empty
          .commit(AnnotationLayer.empty.adding(mark('a')), select: 'a')
          .amend(AnnotationLayer.empty.adding(mark('a')));

      expect(session.selectedId, 'a');
      expect(session.undo().selectedId, isNull);
    });

    test('selecting a removed element resolves to null', () {
      final AnnotationSession session = AnnotationSession.empty
          .commit(AnnotationLayer.empty.adding(mark('a')), select: 'a')
          .commit(AnnotationLayer.empty);
      expect(session.selected, isNull);
    });

    test('history is bounded so a long session cannot grow without limit', () {
      AnnotationSession session = AnnotationSession.empty;
      for (int i = 0; i < 100; i++) {
        session = session.commit(session.layer.adding(mark('m$i')));
      }
      expect(session.history.length, lessThanOrEqualTo(40));
      // The most recent history is what was kept.
      expect(session.canUndo, isTrue);
      expect(idsOf(session.undo().layer).length, 99);
    });

    test('clear drops the layer and the history together', () {
      final AnnotationSession session = AnnotationSession.empty
          .commit(AnnotationLayer.empty.adding(mark('a')))
          .clear();
      expect(session.hasChanges, isFalse);
      expect(session.canUndo, isFalse);
    });
  });
}
