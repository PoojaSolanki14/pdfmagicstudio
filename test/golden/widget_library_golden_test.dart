@Tags(<String>['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/core/extensions/build_context_x.dart';
import 'package:pdf_magic_studio/core/theme/app_spacing.dart';
import 'package:pdf_magic_studio/core/widgets/app_buttons.dart';
import 'package:pdf_magic_studio/core/widgets/state_views.dart';
import 'package:pdf_magic_studio/core/widgets/tool_card.dart';

import 'golden_harness.dart';

/// Goldens for the shared component library.
///
/// The widget tests beside these assert behaviour — that a button is not
/// tappable while loading, that a retry appears only for a failure retrying can
/// fix. What they cannot assert is what any of it looks like, and this app has
/// already shipped a defect of exactly that kind: `ListTile` titles painted
/// white on white in the light theme, so every tool name was a blank row. The
/// widget tests passed, because finding text by its string does not care what
/// colour it is painted. A golden does.
void main() {
  setUpAll(loadAppFonts);

  group('PrimaryButton', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('renders its three states in $suffix', (
        WidgetTester tester,
      ) async {
        // The three together in one image, because what matters about them is
        // that they are the same size: a button that shrinks when it starts
        // loading moves everything under it.
        await expectGolden(
          tester,
          const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  PrimaryButton(label: 'Merge PDFs', onPressed: _noop),
                  AppSpacing.vLg,
                  PrimaryButton(
                    label: 'Merge PDFs',
                    isLoading: true,
                    onPressed: _noop,
                  ),
                  AppSpacing.vLg,
                  PrimaryButton(label: 'Merge PDFs', onPressed: null),
                  AppSpacing.vXxl,
                  SecondaryButton(label: 'Cancel', onPressed: _noop),
                  AppSpacing.vLg,
                  GradientButton(label: 'Upgrade to Pro', onPressed: _noop),
                ],
              ),
            ),
          ),
          name: 'buttons.states.phone.$suffix',
          brightness: brightness,
          // The loading button's spinner turns for as long as it is shown.
          settle: false,
        );
      });
    });
  });

  group('EmptyStateView', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('with an action in $suffix', (WidgetTester tester) async {
        await expectGolden(
          tester,
          const Scaffold(
            body: EmptyStateView(
              icon: Icons.folder_open_rounded,
              title: 'No documents yet',
              message:
                  'Import a PDF from this device or your cloud storage to '
                  'get started.',
              actionLabel: 'Import a PDF',
              onAction: _noop,
            ),
          ),
          name: 'empty-state.with-action.phone.$suffix',
          brightness: brightness,
        );
      });
    });
  });

  group('ErrorStateView', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('offline, which offers a retry, in $suffix', (
        WidgetTester tester,
      ) async {
        await expectGolden(
          tester,
          const Scaffold(
            body: ErrorStateView(
              failure: NetworkFailure(
                message:
                    'This tool needs a connection. Everything else here runs '
                    'on your device.',
              ),
              onRetry: _noop,
            ),
          ),
          name: 'error-state.offline.phone.$suffix',
          brightness: brightness,
        );
      });

      testWidgets('a failure retrying cannot fix, in $suffix', (
        WidgetTester tester,
      ) async {
        // No retry button. Rendering it is the regression — an offer to try
        // again that cannot work is worse than no offer.
        await expectGolden(
          tester,
          const Scaffold(
            body: ErrorStateView(
              failure: ValidationFailure(
                message: 'That page range goes past the end of the document.',
              ),
              onRetry: _noop,
            ),
          ),
          name: 'error-state.not-retryable.phone.$suffix',
          brightness: brightness,
        );
      });
    });
  });

  group('ToolGridCard', () {
    for (final GoldenDevice device in GoldenDevice.values) {
      forEachBrightness((Brightness brightness, String suffix) {
        testWidgets('the grid on a ${device.label} in $suffix', (
          WidgetTester tester,
        ) async {
          // Both breakpoints, because the column count changes between them and
          // a card that only ever renders two-up hides how its title wraps in a
          // narrower cell.
          await expectGolden(
            tester,
            const _ToolGrid(),
            name: 'tool-card.grid.${device.label}.$suffix',
            device: device,
            brightness: brightness,
          );
        });
      });
    }
  });

  group('the tool card in its other two shapes', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('list and quick-action rows in $suffix', (
        WidgetTester tester,
      ) async {
        // Same tool, three presentations. Together in one image because the
        // thing worth seeing is that they agree: the same icon, the same tint,
        // the same Pro badge on the same tools.
        await expectGolden(
          tester,
          const _ToolRows(),
          name: 'tool-card.rows.phone.$suffix',
          brightness: brightness,
        );
      });
    });
  });

  group('SocialSignInButton', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('the three providers in $suffix', (
        WidgetTester tester,
      ) async {
        // These are the one place in the app where a brand's own colours
        // override the theme, so they are where a dark-mode contrast problem
        // is most likely to be invisible in code review.
        await expectGolden(
          tester,
          const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  SocialSignInButton(
                    label: 'Continue with Google',
                    icon: Icons.g_mobiledata_rounded,
                    onPressed: _noop,
                  ),
                  AppSpacing.vLg,
                  SocialSignInButton(
                    label: 'Continue with Apple',
                    icon: Icons.apple_rounded,
                    onPressed: _noop,
                  ),
                  AppSpacing.vLg,
                  SocialSignInButton(
                    label: 'Continue with email',
                    icon: Icons.mail_outline_rounded,
                    onPressed: _noop,
                  ),
                ],
              ),
            ),
          ),
          name: 'sign-in-buttons.providers.phone.$suffix',
          brightness: brightness,
        );
      });
    });
  });

  group('loading states', () {
    forEachBrightness((Brightness brightness, String suffix) {
      testWidgets('the file list skeleton in $suffix', (
        WidgetTester tester,
      ) async {
        await expectGolden(
          tester,
          const Scaffold(
            body: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  FileTileSkeleton(),
                  FileTileSkeleton(),
                  FileTileSkeleton(),
                ],
              ),
            ),
          ),
          name: 'skeleton.file-list.phone.$suffix',
          brightness: brightness,
          // The shimmer repeats for as long as the widget is on screen.
          settle: false,
        );
      });
    });
  });

  group('type scale', () {
    testWidgets('every style at its intended size and weight', (
      WidgetTester tester,
    ) async {
      // One image of the whole scale. It is the cheapest way to catch a change
      // to a shared style — a nudged letter-spacing, a weight that moved from
      // 600 to 500 — that would otherwise show up as a diff on twenty
      // unrelated screen goldens with no obvious common cause.
      await expectGolden(
        tester,
        const _TypeSpecimen(),
        name: 'typography.scale.phone.light',
      );
    });

    testWidgets('at the largest text scale a phone offers', (
      WidgetTester tester,
    ) async {
      // Accessibility text sizes are where fixed-height rows clip and two-line
      // labels become four. 2.0 is roughly the top of the Android range.
      await expectGolden(
        tester,
        const Scaffold(
          body: EmptyStateView(
            icon: Icons.folder_open_rounded,
            title: 'No documents yet',
            message:
                'Import a PDF from this device or your cloud storage to get '
                'started.',
            actionLabel: 'Import a PDF',
            onAction: _noop,
          ),
        ),
        name: 'empty-state.text-scale-2x.phone.light',
        textScale: 2,
      );
    });
  });
}

void _noop() {}

/// A slice of the real tool grid, laid out the way the tools screen lays it out.
class _ToolGrid extends StatelessWidget {
  const _ToolGrid();

  @override
  Widget build(BuildContext context) {
    // Named tools rather than `PdfToolCatalog.all.take(6)`: a golden whose
    // content depends on catalogue *order* changes when a tool is inserted,
    // which is a diff nobody can read. These six are picked to cover a free
    // tool, a Pro one, a long title that has to wrap, and three categories.
    final List<PdfTool> tools = <String>[
      'merge',
      'split',
      'compress',
      'pdf-to-word',
      'protect',
      'ocr',
    ].map((String id) => PdfToolCatalog.byId(id)!).toList();

    return Scaffold(
      body: Padding(
        padding: context.pageGutter,
        child: GridView.count(
          // The home screen's own delegate, down to the aspect ratio. A golden
          // laid out with numbers invented for the test proves the card renders
          // and proves nothing about whether it fits where it is used — the
          // first version of this used 1.05 and overflowed by 29 pixels, which
          // says more about the test than about the card.
          crossAxisCount: context.toolGridColumns,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.96,
          children: <Widget>[
            for (final PdfTool tool in tools)
              ToolGridCard(tool: tool, onTap: _noop),
          ],
        ),
      ),
    );
  }
}

/// The list and quick-action presentations of the same tools.
class _ToolRows extends StatelessWidget {
  const _ToolRows();

  @override
  Widget build(BuildContext context) {
    final List<PdfTool> tools = <String>[
      'merge',
      'pdf-to-word',
      'scan',
    ].map((String id) => PdfToolCatalog.byId(id)!).toList();

    return Scaffold(
      body: Padding(
        padding: context.pageGutter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppSpacing.vLg,
            for (final PdfTool tool in tools)
              ToolListTile(tool: tool, onTap: _noop),
            AppSpacing.vXxl,
            SizedBox(
              height: 104,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  for (final PdfTool tool in tools)
                    ToolQuickAction(tool: tool, onTap: _noop),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every style in the type scale, labelled with its own name.
class _TypeSpecimen extends StatelessWidget {
  const _TypeSpecimen();

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final Map<String, TextStyle?> styles = <String, TextStyle?>{
      'displaySmall': t.displaySmall,
      'headlineMedium': t.headlineMedium,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge,
      'labelSmall': t.labelSmall,
    };

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final MapEntry<String, TextStyle?> style in styles.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(style.key, style: style.value),
              ),
          ],
        ),
      ),
    );
  }
}
