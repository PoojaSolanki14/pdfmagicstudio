import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/config/build_phase.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_task.dart';

void main() {
  group('AiTask catalog agreement', () {
    // The tools screen, the router and this enum must agree about what exists.
    // A task whose id does not resolve is a button that routes to the
    // in-development screen forever, and nothing else would catch it.
    test('every task maps to a real catalog tool', () {
      for (final AiTask task in AiTask.values) {
        final PdfTool? tool = PdfToolCatalog.byId(task.toolId);
        expect(tool, isNotNull, reason: task.toolId);
        expect(tool!.category, ToolCategory.intelligence, reason: task.toolId);
      }
    });

    test('every AI-category tool has a task backing it', () {
      for (final PdfTool tool in PdfToolCatalog.byCategory(
        ToolCategory.intelligence,
      )) {
        expect(AiTask.forToolId(tool.id), isNotNull, reason: tool.id);
      }
    });

    // These leave the device and cost money to run. Both flags are what the
    // in-development screen and the entitlement layer read.
    test('every task is flagged as premium and network-bound', () {
      for (final AiTask task in AiTask.values) {
        final PdfTool tool = PdfToolCatalog.byId(task.toolId)!;
        expect(tool.requiresNetwork, isTrue, reason: task.toolId);
        expect(tool.isPremium, isTrue, reason: task.toolId);
      }
    });

    test('the tools ship in the phase this build declares', () {
      for (final AiTask task in AiTask.values) {
        final PdfTool tool = PdfToolCatalog.byId(task.toolId)!;
        expect(BuildPhase.hasShipped(tool.availableFromPhase), isTrue);
      }
    });

    test('unknown ids resolve to nothing', () {
      expect(AiTask.forToolId('merge'), isNull);
      expect(AiTask.forToolId(''), isNull);
    });
  });

  group('response shape', () {
    // Citations attach to spans of free text; a schema-constrained answer has no
    // free text to attach them to. The API rejects a request asking for both, so
    // the split is per tool — and it must stay a split.
    test('a task cites or is structured, never both', () {
      for (final AiTask task in AiTask.values) {
        expect(task.isCited && task.isStructured, isFalse, reason: task.toolId);
        expect(task.isCited || task.isStructured, isTrue, reason: task.toolId);
      }
    });

    // "Where did that come from" is the question users actually have about a
    // chat answer and a summary. Losing citations on either would gut the tool.
    test('the tools whose answers must be checkable cite', () {
      expect(AiTask.chat.isCited, isTrue);
      expect(AiTask.summarise.isCited, isTrue);
    });

    // A CSV with a missing column or a card with no answer is not a partial
    // success; it is unusable. Those two are validated against a schema.
    test('the tools whose output must parse are structured', () {
      expect(AiTask.tables.isStructured, isTrue);
      expect(AiTask.study.isStructured, isTrue);
    });

    test('only chat converses', () {
      expect(AiTask.chat.isConversational, isTrue);
      for (final AiTask task in AiTask.values) {
        if (task == AiTask.chat) continue;
        expect(task.isConversational, isFalse, reason: task.toolId);
      }
    });

    // A `.csv` goes to the output folder and the share sheet; the Files tab is a
    // PDF library. Phase 8 set that rule and this is the only task that hits it.
    test('only table extraction produces a file', () {
      expect(AiTask.tables.producesFile, isTrue);
      expect(AiTask.summarise.producesFile, isFalse);
    });
  });

  group('honest limits', () {
    // Every one of these is shown before the tool runs. A task that shipped
    // without one would be the only tool in the app that does not say what it
    // cannot do.
    test('every task states what its output cannot do', () {
      for (final AiTask task in AiTask.values) {
        expect(task.limitation.trim(), isNotEmpty, reason: task.toolId);
        expect(task.detail.trim(), isNotEmpty, reason: task.toolId);
      }
    });

    test('every task names a distinct endpoint', () {
      final Set<String> endpoints = AiTask.values
          .map((AiTask t) => t.endpoint)
          .toSet();
      expect(endpoints, hasLength(AiTask.values.length));
    });
  });

  group('AiTaskRequest.options', () {
    // Sending `language` on a summarise request would be harmless and
    // misleading in a service log — and the log is where somebody eventually
    // debugs this.
    test('each task sends only the options it uses', () {
      expect(
        const AiTaskRequest(
          task: AiTask.summarise,
          summaryLength: SummaryLength.detailed,
        ).options,
        <String, String>{'length': 'detailed'},
      );

      expect(
        const AiTaskRequest(
          task: AiTask.translate,
          language: TranslationLanguage.german,
        ).options,
        <String, String>{'language': 'de'},
      );

      expect(
        const AiTaskRequest(task: AiTask.study, cardCount: 30).options,
        <String, String>{'count': '30'},
      );
    });

    test('the tasks with no options send none', () {
      expect(const AiTaskRequest(task: AiTask.tables).options, isEmpty);
      expect(const AiTaskRequest(task: AiTask.chat).options, isEmpty);
    });

    // A summarise request that carried a language would be a request whose
    // shape depends on a field the task ignores.
    test('an unused field does not leak into the payload', () {
      const AiTaskRequest request = AiTaskRequest(
        task: AiTask.summarise,
        language: TranslationLanguage.polish,
        cardCount: 99,
      );
      expect(request.options.keys, <String>['length']);
    });
  });

  group('TranslationLanguage', () {
    test('every language carries an ISO 639-1 code', () {
      for (final TranslationLanguage language in TranslationLanguage.values) {
        expect(language.code, hasLength(2), reason: language.label);
        expect(language.label.trim(), isNotEmpty);
      }
    });

    test('codes are unique', () {
      final Set<String> codes = TranslationLanguage.values
          .map((TranslationLanguage l) => l.code)
          .toSet();
      expect(codes, hasLength(TranslationLanguage.values.length));
    });
  });
}
