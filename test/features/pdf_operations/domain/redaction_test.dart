import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/redaction.dart';

RedactionArea area(
  String id,
  int pageIndex, {
  Rect bounds = const Rect.fromLTWH(0.1, 0.1, 0.3, 0.05),
}) => RedactionArea(id: id, pageIndex: pageIndex, bounds: bounds);

void main() {
  group('RedactionArea', () {
    test('a real box is usable', () {
      expect(area('a', 0).isUsable, isTrue);
    });

    test('a mis-touch is not', () {
      // A tap that slips produces a near-zero rectangle. Honouring it would
      // flatten a page — losing its text — to remove nothing at all.
      expect(
        area(
          'a',
          0,
          bounds: const Rect.fromLTWH(0.5, 0.5, 0.001, 0.2),
        ).isUsable,
        isFalse,
      );
      expect(area('a', 0, bounds: Rect.zero).isUsable, isFalse);
    });
  });

  group('RedactionPlan', () {
    test('an untouched plan is empty', () {
      expect(RedactionPlan.empty.isEmpty, isTrue);
      expect(RedactionPlan.empty.pageIndices, isEmpty);
    });

    test('unusable areas do not make a plan runnable', () {
      final RedactionPlan plan = RedactionPlan.empty.adding(
        area('a', 0, bounds: Rect.zero),
      );
      expect(plan.areas, hasLength(1));
      expect(plan.isEmpty, isTrue);
    });

    test('pages come back ascending and deduplicated', () {
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 4))
          .adding(area('b', 1))
          .adding(area('c', 4));
      expect(plan.pageIndices, <int>[1, 4]);
    });

    test('only the areas on a page come back for it', () {
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 0))
          .adding(area('b', 2))
          .adding(area('c', 0));
      expect(plan.onPage(0).map((RedactionArea a) => a.id), <String>['a', 'c']);
      expect(plan.onPage(1), isEmpty);
    });

    test('removing takes out exactly one area', () {
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 0))
          .adding(area('b', 0));
      expect(plan.removing('a').usable.map((RedactionArea a) => a.id), <String>[
        'b',
      ]);
    });

    test('clearing a page leaves the others alone', () {
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 0))
          .adding(area('b', 1))
          .adding(area('c', 1));
      expect(plan.clearingPage(1).pageIndices, <int>[0]);
    });

    test('replacing keeps position and identity', () {
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 0))
          .adding(area('b', 0));
      final RedactionPlan moved = plan.replacing(
        area('a', 0, bounds: const Rect.fromLTWH(0.5, 0.5, 0.2, 0.2)),
      );
      expect(moved.usable.first.id, 'a');
      expect(moved.usable.first.bounds.left, 0.5);
      expect(moved.usable, hasLength(2));
    });

    test('describes boxes and pages separately', () {
      // Both numbers matter: one box on each of ten pages costs ten flattened
      // pages, and ten boxes on one page costs one.
      final RedactionPlan plan = RedactionPlan.empty
          .adding(area('a', 0))
          .adding(area('b', 0))
          .adding(area('c', 3));
      expect(plan.describe(), '3 areas on 2 pages');
    });

    test('describes a single area in the singular', () {
      expect(
        RedactionPlan.empty.adding(area('a', 0)).describe(),
        '1 area on 1 page',
      );
    });

    test('says nothing is marked when nothing is', () {
      expect(RedactionPlan.empty.describe(), 'Nothing marked yet');
    });
  });
}
