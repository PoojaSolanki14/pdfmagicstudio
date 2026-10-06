import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';

/// Guards the one theme defect that is invisible to every other kind of test.
///
/// `AppTypography` builds a colourless type scale so a single scale can serve
/// both brightnesses, and `ThemeData` resolves those nulls for `theme.textTheme`
/// on the way in. Component sub-themes do not get that treatment: they hold
/// their own copy of whatever style they were handed. A style with a null colour
/// reaches dart:ui, which paints opaque white — legible on nothing.
///
/// It shipped exactly that way once: `ListTile` titles and `Chip` labels were
/// white in the light theme, so "Merge PDF", "Theme" and every filter chip were
/// blank rows, while their subtitles — which carry an explicit colour — looked
/// fine. Nothing threw, no golden existed, and the widget tests passed, because
/// finding text by its string does not care what colour it is painted.
void main() {
  // Every case is a `testWidgets` even where no widget is pumped: `AppTheme`
  // reaches the asset bundle through google_fonts, and outside the widget
  // binding that lookup has nothing to resolve against. Which face it settles
  // on is `bundled_fonts_test.dart`'s question; colour is all this file
  // asserts, and colour is what the face does not change.

  /// Every style the type scale defines, by name, for a legible failure.
  Map<String, TextStyle?> stylesOf(TextTheme t) => <String, TextStyle?>{
    'displayLarge': t.displayLarge,
    'displayMedium': t.displayMedium,
    'displaySmall': t.displaySmall,
    'headlineLarge': t.headlineLarge,
    'headlineMedium': t.headlineMedium,
    'headlineSmall': t.headlineSmall,
    'titleLarge': t.titleLarge,
    'titleMedium': t.titleMedium,
    'titleSmall': t.titleSmall,
    'bodyLarge': t.bodyLarge,
    'bodyMedium': t.bodyMedium,
    'bodySmall': t.bodySmall,
    'labelLarge': t.labelLarge,
    'labelMedium': t.labelMedium,
    'labelSmall': t.labelSmall,
  };

  // Built inside each test rather than here: a theme constructed while the
  // suite is still being collected runs before the binding is ready.
  for (final (String name, ThemeData Function() build)
      in <(String, ThemeData Function())>[
        ('light', () => AppTheme.light),
        ('dark', () => AppTheme.dark),
      ]) {
    group('$name theme', () {
      testWidgets('every text style carries a colour', (WidgetTester _) async {
        final ThemeData theme = build();
        stylesOf(theme.textTheme).forEach((String key, TextStyle? style) {
          expect(
            style?.color,
            isNotNull,
            reason: '$key has no colour, so dart:ui will paint it white',
          );
        });
      });

      testWidgets('sub-themes that supply a text style carry a colour', (
        WidgetTester _,
      ) async {
        final ThemeData theme = build();
        // These two hand their style straight to a component that does not set
        // a foreground colour of its own, so a null here is painted white.
        // Buttons are deliberately absent: `ButtonStyleButton` overwrites the
        // text style's colour with its resolved foreground colour.
        expect(
          theme.listTileTheme.titleTextStyle?.color,
          theme.colorScheme.onSurface,
          reason: 'ListTile titles would be invisible',
        );
        expect(
          theme.chipTheme.labelStyle?.color,
          isNotNull,
          reason: 'Chip labels would be invisible',
        );
      });
    });
  }

  testWidgets('a ListTile title is painted, not left white', (
    WidgetTester tester,
  ) async {
    final ThemeData theme = AppTheme.light;

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: ListTile(title: Text('Merge PDF'), subtitle: Text('Combine')),
        ),
      ),
    );

    final RenderParagraph title = tester.renderObject<RenderParagraph>(
      find.text('Merge PDF'),
    );

    expect(title.text.style?.color, theme.colorScheme.onSurface);
    expect(
      title.text.style?.color,
      isNot(const Color(0xFFFFFFFF)),
      reason: 'the dart:ui default — the exact symptom this test exists for',
    );
  });
}
