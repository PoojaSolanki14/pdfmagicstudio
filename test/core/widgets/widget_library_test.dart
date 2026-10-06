import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/core/widgets/app_buttons.dart';
import 'package:pdf_magic_studio/core/widgets/state_views.dart';
import 'package:pdf_magic_studio/core/widgets/tool_card.dart';

/// Widget tests for the shared component library.
///
/// These cover the behaviours that are easy to regress and expensive to notice:
/// a button that stays tappable while loading, an error view that offers retry
/// for a failure retrying cannot fix, a tool card that loses its Pro badge.
Widget _host(Widget child, {Brightness brightness = Brightness.light}) {
  return MaterialApp(
    theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('PrimaryButton', () {
    testWidgets('invokes its callback when enabled', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(PrimaryButton(label: 'Merge', onPressed: () => taps++)),
      );

      await tester.tap(find.text('Merge'));
      expect(taps, 1);
    });

    testWidgets('is not tappable while loading', (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(
          PrimaryButton(
            label: 'Merge',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(taps, 0);
    });

    testWidgets(
      'keeps its label in the tree while loading so the width holds',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _host(
            const PrimaryButton(
              label: 'Compress',
              isLoading: true,
              onPressed: null,
            ),
          ),
        );

        expect(find.text('Compress'), findsOneWidget);
      },
    );

    testWidgets('is disabled when isEnabled is false', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(
          PrimaryButton(label: 'Go', isEnabled: false, onPressed: () => taps++),
        ),
      );

      await tester.tap(find.byType(FilledButton));
      expect(taps, 0);
    });
  });

  group('EmptyStateView', () {
    testWidgets('renders its message and action', (WidgetTester tester) async {
      int actions = 0;
      await tester.pumpWidget(
        _host(
          EmptyStateView(
            icon: Icons.folder_open_rounded,
            title: 'No files',
            message: 'Import one to get started',
            actionLabel: 'Import',
            onAction: () => actions++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No files'), findsOneWidget);
      expect(find.text('Import one to get started'), findsOneWidget);

      await tester.tap(find.text('Import'));
      expect(actions, 1);
    });

    testWidgets('omits the action when none is supplied', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const EmptyStateView(
            icon: Icons.star_outline_rounded,
            title: 'No favourites',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsNothing);
    });
  });

  group('ErrorStateView', () {
    testWidgets('offers retry for a retryable failure', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(ErrorStateView(failure: const NetworkFailure(), onRetry: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('You are offline'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('withholds retry when retrying cannot help', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ErrorStateView(failure: const PdfPasswordFailure(), onRetry: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsNothing);
    });
  });

  group('ToolGridCard', () {
    testWidgets('shows a Pro badge only for premium tools', (
      WidgetTester tester,
    ) async {
      final PdfTool free = PdfToolCatalog.byId('merge')!;
      final PdfTool premium = PdfToolCatalog.byId('pdf-to-word')!;

      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 180,
            height: 180,
            child: ToolGridCard(tool: free, onTap: () {}),
          ),
        ),
      );
      expect(find.text('PRO'), findsNothing);

      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 180,
            height: 180,
            child: ToolGridCard(tool: premium, onTap: () {}),
          ),
        ),
      );
      expect(find.text('PRO'), findsOneWidget);
    });

    testWidgets('reports itself as a button to assistive technology', (
      WidgetTester tester,
    ) async {
      final PdfTool tool = PdfToolCatalog.byId('split')!;
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 180,
            height: 180,
            child: ToolGridCard(tool: tool, onTap: () {}),
          ),
        ),
      );

      final SemanticsNode node = tester.getSemantics(find.byType(ToolGridCard));

      final SemanticsData data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      // Announced once, from the visible text — not duplicated by a manual
      // label on the wrapper.
      expect(node.label, contains(tool.label));
      expect(node.label, contains(tool.description));
    });
  });

  group('AppTheme', () {
    testWidgets('builds in both brightnesses with its tokens intact', (
      WidgetTester tester,
    ) async {
      for (final Brightness brightness in Brightness.values) {
        await tester.pumpWidget(
          _host(const Text('probe'), brightness: brightness),
        );
        // MaterialApp lerps between themes; settle before reading it back.
        await tester.pumpAndSettle();

        final ThemeData theme = Theme.of(tester.element(find.text('probe')));
        expect(theme.brightness, brightness);
        expect(theme.useMaterial3, isTrue);
        expect(theme.cardTheme.shape, isNotNull);
        expect(theme.navigationBarTheme.height, 68);
        expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      }
    });
  });
}
