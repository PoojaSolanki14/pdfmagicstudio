import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_conversation.dart';
import 'package:pdf_magic_studio/features/intelligence/domain/ai_task.dart';
import 'package:pdf_magic_studio/features/intelligence/presentation/ai_chat_screen.dart';
import 'package:pdf_magic_studio/features/intelligence/presentation/ai_task_screen.dart';
import 'package:pdf_magic_studio/features/intelligence/presentation/widgets/ai_message_bubble.dart';

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(theme: AppTheme.light, home: child),
    ),
  );
  // `settle: false` for anything holding a progress indicator — its animation
  // never ends, so settling would time out rather than reach a steady frame.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

PdfTool toolFor(String id) => PdfToolCatalog.byId(id)!;

void main() {
  // Every AI screen must render its honest state in a build with no gateway
  // *without touching a bootstrap-supplied service*. That is not a detail of the
  // test harness: it is what lets the screen say "not in this build" rather than
  // throwing on a provider that only exists in a fully booted app.
  group('an unconfigured build', () {
    testWidgets('chat says the capability is not present', (
      WidgetTester tester,
    ) async {
      await pump(tester, AiChatScreen(tool: toolFor('ai-chat')));

      expect(find.text('Not in this build'), findsOneWidget);
      // Points at what does work rather than leaving a dead end.
      expect(find.textContaining('PDF to Text'), findsOneWidget);
    });

    testWidgets('each task screen says the capability is not present', (
      WidgetTester tester,
    ) async {
      for (final AiTask task in AiTask.values) {
        if (task.isConversational) continue;

        await pump(
          tester,
          AiTaskScreen(tool: toolFor(task.toolId), task: task),
        );
        expect(
          find.text('Not in this build'),
          findsOneWidget,
          reason: task.toolId,
        );
      }
    });

    testWidgets('the screen names the define that would light it up', (
      WidgetTester tester,
    ) async {
      await pump(tester, AiChatScreen(tool: toolFor('ai-chat')));
      expect(find.textContaining('AI_API_BASE_URL'), findsOneWidget);
    });

    // The reason there is a gateway at all, stated where someone configuring
    // the build will read it.
    testWidgets('it explains why no key ships in the app', (
      WidgetTester tester,
    ) async {
      await pump(tester, AiChatScreen(tool: toolFor('ai-chat')));
      expect(
        find.textContaining('No model API key ships in the app'),
        findsOneWidget,
      );
    });
  });

  group('AiMessageBubble', () {
    testWidgets('renders an answer with its citation chips', (
      WidgetTester tester,
    ) async {
      AiCitation? tapped;

      await pump(
        tester,
        Scaffold(
          body: AiMessageBubble(
            message: const AiMessage(
              role: AiRole.assistant,
              text: 'The lease runs for five years.',
              citations: <AiCitation>[
                AiCitation(quotedText: 'five years', startPage: 3, endPage: 4),
              ],
            ),
            onCitationTap: (AiCitation citation) => tapped = citation,
          ),
        ),
      );

      expect(find.text('The lease runs for five years.'), findsOneWidget);
      expect(find.text('pp. 3–4'), findsOneWidget);

      // The chip is a destination, not a footnote — that is the whole reason
      // this tool belongs in a PDF app.
      await tester.tap(find.text('pp. 3–4'));
      await tester.pumpAndSettle();
      expect(tapped?.pageIndex, 2);
    });

    testWidgets('a refusal is shown as a decision, not an error', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        const Scaffold(
          body: AiMessageBubble(
            message: AiMessage(
              role: AiRole.assistant,
              text: '',
              refusalReason: 'That is outside what I will help with.',
            ),
            onCitationTap: null,
          ),
        ),
      );

      expect(
        find.text('That is outside what I will help with.'),
        findsOneWidget,
      );
      // No copy affordance on an answer that was never given.
      expect(find.text('Copy'), findsNothing);
    });

    testWidgets('a failed turn keeps the text it managed to produce', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        const Scaffold(
          body: AiMessageBubble(
            message: AiMessage(
              role: AiRole.assistant,
              text: 'Two paragraphs arrived before it stopped',
              failure: NetworkFailure(
                message: 'The answer stopped arriving partway through.',
              ),
            ),
            onCitationTap: null,
          ),
        ),
      );

      expect(find.textContaining('Two paragraphs arrived'), findsOneWidget);
      expect(find.textContaining('as far as it got'), findsOneWidget);
    });

    testWidgets('a waiting answer says what it is doing', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        const Scaffold(
          body: AiMessageBubble(
            message: AiMessage(
              role: AiRole.assistant,
              text: '',
              isStreaming: true,
            ),
            onCitationTap: null,
          ),
        ),
        settle: false,
      );

      expect(find.text('Reading the document'), findsOneWidget);
    });
  });
}
