import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/config/build_phase.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';

void main() {
  group('PdfToolCatalog integrity', () {
    test('tool ids are unique', () {
      final Set<String> ids = PdfToolCatalog.all
          .map((PdfTool t) => t.id)
          .toSet();
      expect(ids.length, PdfToolCatalog.all.length);
    });

    test('every tool is reachable by id', () {
      for (final PdfTool tool in PdfToolCatalog.all) {
        expect(PdfToolCatalog.byId(tool.id), same(tool));
      }
      expect(PdfToolCatalog.byId('does-not-exist'), isNull);
    });

    test('grouping covers the catalogue exactly once', () {
      final int grouped = PdfToolCatalog.grouped().values.fold(
        0,
        (int sum, List<PdfTool> tools) => sum + tools.length,
      );
      expect(grouped, PdfToolCatalog.all.length);
    });

    test('featured tools all exist in the catalogue', () {
      for (final PdfTool tool in PdfToolCatalog.featured) {
        expect(PdfToolCatalog.all, contains(tool));
      }
    });

    test('every phase is within the plan', () {
      for (final PdfTool tool in PdfToolCatalog.all) {
        expect(tool.availableFromPhase, greaterThanOrEqualTo(1));
        expect(tool.availableFromPhase, lessThanOrEqualTo(BuildPhase.total));
      }
    });

    test('network-dependent tools are never on-device only by mistake', () {
      // Every AI and cloud tool must be flagged as requiring a connection —
      // the offline banner and the entitlement checks both key off this.
      for (final PdfTool tool in PdfToolCatalog.all) {
        if (tool.category == ToolCategory.intelligence ||
            tool.category == ToolCategory.cloud) {
          expect(
            tool.requiresNetwork,
            isTrue,
            reason: '${tool.id} should require a network',
          );
        }
      }
    });

    test('descriptions are one line and unpunctuated', () {
      for (final PdfTool tool in PdfToolCatalog.all) {
        expect(tool.description.endsWith('.'), isFalse, reason: tool.id);
        expect(tool.description.contains('\n'), isFalse, reason: tool.id);
      }
    });
  });

  group('PdfToolCatalog.search', () {
    test('matches labels', () {
      final List<PdfTool> results = PdfToolCatalog.search('merge');
      expect(results.map((PdfTool t) => t.id), contains('merge'));
    });

    test('matches format synonyms, not just labels', () {
      expect(
        PdfToolCatalog.search('docx').map((PdfTool t) => t.id),
        contains('pdf-to-word'),
      );
      expect(
        PdfToolCatalog.search('password').map((PdfTool t) => t.id),
        contains('protect'),
      );
      expect(
        PdfToolCatalog.search('receipt').map((PdfTool t) => t.id),
        contains('scan'),
      );
    });

    test('is case-insensitive and returns everything for an empty query', () {
      expect(PdfToolCatalog.search('MERGE'), isNotEmpty);
      expect(PdfToolCatalog.search('   ').length, PdfToolCatalog.all.length);
    });

    test('returns nothing for an unmatched query', () {
      expect(PdfToolCatalog.search('zzzzz'), isEmpty);
    });
  });

  group('BuildPhase', () {
    test('reports shipped phases against the current build', () {
      expect(BuildPhase.hasShipped(BuildPhase.current), isTrue);
      expect(BuildPhase.hasShipped(BuildPhase.current + 1), isFalse);
    });

    test('names every phase in the plan', () {
      for (int phase = 1; phase <= BuildPhase.total; phase++) {
        expect(BuildPhase.nameOf(phase), isNot('a future release'));
      }
    });

    test('the plan is complete, so no tool routes to a placeholder', () {
      // The two halves of the same claim. `isPlanComplete` is what stops the
      // About row naming a phase; this asserts the thing that makes that
      // honest — that nothing in the catalog is still waiting on one.
      expect(BuildPhase.isPlanComplete, isTrue);

      final Iterable<String> unshipped = PdfToolCatalog.all
          .where((PdfTool t) => !BuildPhase.hasShipped(t.availableFromPhase))
          .map((PdfTool t) => t.id);

      expect(
        unshipped,
        isEmpty,
        reason:
            'these tools route to the in-development screen while the About '
            'row says the plan is finished',
      );
    });
  });
}
