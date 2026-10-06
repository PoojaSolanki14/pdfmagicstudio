import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/constants/pdf_tool_catalog.dart';
import 'package:pdf_magic_studio/core/error/failure.dart';
import 'package:pdf_magic_studio/core/extensions/build_context_x.dart';
import 'package:pdf_magic_studio/core/theme/app_colors.dart';
import 'package:pdf_magic_studio/core/theme/app_spacing.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/core/widgets/app_buttons.dart';
import 'package:pdf_magic_studio/core/widgets/state_views.dart';
import 'package:pdf_magic_studio/core/widgets/tool_card.dart';

import '../support/app_fonts.dart';

/// Accessibility guarantees for the shared component library.
///
/// Two kinds of check, because one tool does not cover both halves of the
/// problem.
///
/// **Flutter's guidelines** answer the structural questions: is this control big
/// enough for a fingertip, and does a screen reader have a name to read out.
/// Both are exact, and both catch things that are invisible while building.
///
/// **Contrast is computed here instead.** `textContrastGuideline` samples the
/// pixels inside each text node and averages them, so a short line of small text
/// is dominated by its antialiased edges: it reports 1.94:1 for
/// `onSurfaceVariant` on `surface`, which is really 6.3:1, and passes the same
/// pairing when the string is long enough to wrap. Taking that at face value
/// means either ignoring the failures — which is how a real one gets through —
/// or lightening a colour that was never the problem. The ratios below are
/// computed from the tokens themselves, which is what WCAG actually specifies.
void main() {
  setUpAll(loadAppFonts);

  Widget host(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    );
  }

  /// Tap target size and semantic labelling, over whatever is pumped.
  Future<void> expectUsable(WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  }

  group('every control is big enough and says what it is', () {
    for (final Brightness brightness in Brightness.values) {
      testWidgets('the buttons, in ${brightness.name}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                PrimaryButton(label: 'Merge PDFs', onPressed: _noop),
                AppSpacing.vLg,
                SecondaryButton(label: 'Cancel', onPressed: _noop),
                AppSpacing.vLg,
                GradientButton(label: 'Upgrade to Pro', onPressed: _noop),
                AppSpacing.vLg,
                SocialSignInButton(
                  label: 'Continue with Google',
                  icon: Icons.g_mobiledata_rounded,
                  onPressed: _noop,
                ),
              ],
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();

        await expectUsable(tester);
      });

      testWidgets('the tool cards, in ${brightness.name}', (
        WidgetTester tester,
      ) async {
        // All three presentations. The grid card is the one at risk: its height
        // comes from an aspect ratio rather than a minimum, so a narrower
        // breakpoint could take it under the target size with nothing looking
        // wrong on screen.
        final PdfTool free = PdfToolCatalog.byId('merge')!;
        final PdfTool premium = PdfToolCatalog.byId('pdf-to-word')!;

        await tester.pumpWidget(
          host(
            SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    height: 170,
                    width: 170,
                    child: ToolGridCard(tool: free, onTap: _noop),
                  ),
                  ToolListTile(tool: premium, onTap: _noop),
                  SizedBox(
                    height: 104,
                    child: ToolQuickAction(tool: free, onTap: _noop),
                  ),
                ],
              ),
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();

        await expectUsable(tester);
      });

      testWidgets('the state views, in ${brightness.name}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          host(
            const ErrorStateView(
              failure: NetworkFailure(message: 'This tool needs a connection.'),
              onRetry: _noop,
            ),
            brightness: brightness,
          ),
        );
        await tester.pumpAndSettle();

        await expectUsable(tester);
      });
    }
  });

  group('contrast', () {
    // WCAG 2.1 relative luminance, then the ratio. Twenty lines rather than a
    // dependency, and it is the definition the standard gives.
    double channel(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4) as double;

    double luminance(Color c) =>
        0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);

    double ratio(Color a, Color b) {
      final double la = luminance(a);
      final double lb = luminance(b);
      final double lighter = math.max(la, lb);
      final double darker = math.min(la, lb);
      return (lighter + 0.05) / (darker + 0.05);
    }

    /// AA for body text. Anything the app renders at 14–17px falls here; the
    /// 3:1 relaxation applies only from 18.66px bold or 24px regular, and this
    /// app's largest body style is 15.5px.
    const double aaNormal = 4.5;

    test('the ratio calculation agrees with a known pair', () {
      // Black on white is 21:1 by definition. If this drifts, every assertion
      // below is measuring something other than what it says.
      expect(
        ratio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        ratio(const Color(0xFF767676), const Color(0xFFFFFFFF)),
        closeTo(4.54, 0.05),
      );
    });

    for (final (String name, ThemeData Function() build)
        in <(String, ThemeData Function())>[
          ('light', () => AppTheme.light),
          ('dark', () => AppTheme.dark),
        ]) {
      testWidgets('$name theme text pairs clear AA', (
        WidgetTester tester,
      ) async {
        final ColorScheme scheme = build().colorScheme;

        // Every pairing the app actually paints text with. `onSurfaceVariant`
        // on `surface` is the one with the least headroom — it is the secondary
        // text colour, used for every subtitle and every metadata row, and it
        // is deliberately quieter than the primary text.
        final Map<String, (Color, Color)> pairs = <String, (Color, Color)>{
          'onSurface on surface': (scheme.onSurface, scheme.surface),
          'onSurfaceVariant on surface': (
            scheme.onSurfaceVariant,
            scheme.surface,
          ),
          'onSurface on surfaceContainer': (
            scheme.onSurface,
            scheme.surfaceContainer,
          ),
          'onPrimary on primary': (scheme.onPrimary, scheme.primary),
          'onError on error': (scheme.onError, scheme.error),
          'error on surface': (scheme.error, scheme.surface),
          'primary on surface': (scheme.primary, scheme.surface),
        };

        // Collected rather than asserted one at a time. A bare `expect` in the
        // loop stops at the first pair that fails, which hides the others —
        // and when a colour token moves, it usually takes more than one pairing
        // with it.
        final List<String> below = pairs.entries
            .map(
              (MapEntry<String, (Color, Color)> pair) =>
                  (pair.key, ratio(pair.value.$1, pair.value.$2)),
            )
            .where(((String, double) measured) => measured.$2 < aaNormal)
            .map(
              ((String, double) measured) =>
                  '${measured.$1} (${measured.$2.toStringAsFixed(2)}:1)',
            )
            .toList();

        expect(below, isEmpty, reason: '$name theme pairs below AA');
      });
    }

    test('white text clears AA at every stop of the premium gradient', () {
      // A gradient has no single background colour, so no pair in the theme is
      // ever wrong to look at — the contrast only exists once a label is
      // painted over it. This is the purchase button, and its previous end
      // stop put white text at 3.15:1.
      for (final Color stop in AppColors.premiumGradient) {
        expect(
          ratio(const Color(0xFFFFFFFF), stop),
          greaterThanOrEqualTo(aaNormal),
          reason: 'white on ${stop.toARGB32().toRadixString(16)} is below AA',
        );
      }
    });

    test('the brand gradient is not used behind body text', () {
      // Recorded rather than asserted away: the splash and onboarding gradient
      // runs to a cyan that white text would sit on at about 2:1. It carries
      // display-sized type and artwork, never body copy, and this is the note
      // that says so — if it ever ends up behind a paragraph, the number below
      // is the reason that is a problem.
      final double worst = AppColors.brandGradient
          .map((Color stop) => ratio(const Color(0xFFFFFFFF), stop))
          .reduce(math.min);
      expect(worst, lessThan(aaNormal));
    });
  });

  testWidgets('the page gutter leaves a usable column on a phone', (
    WidgetTester tester,
  ) async {
    // A layout fact worth pinning rather than a guideline: 16 points either
    // side of a 390-point phone leaves 358 for content. A gutter that grew
    // would start wrapping two-line titles into three.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    late double available;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (BuildContext context) {
            available =
                MediaQuery.sizeOf(context).width -
                context.pageGutter.horizontal;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(available, greaterThanOrEqualTo(320));
  });
}

void _noop() {}
