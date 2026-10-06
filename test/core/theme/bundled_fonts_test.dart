import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';
import 'package:pdf_magic_studio/core/theme/app_typography.dart';

/// Guards the failure mode that bundling the type face introduces.
///
/// `bootstrap` sets `allowRuntimeFetching = false`, so a weight that is not in
/// the bundle can no longer be fetched. What happens then is quiet: google_fonts
/// logs, the style keeps its fallback family, and the text renders in the
/// platform face. Every screen is then slightly off — different widths, a
/// different grey — and nothing throws. That is not something anyone catches by
/// looking at a build.
///
/// The checks are deliberately made against the asset manifest rather than by
/// awaiting `GoogleFonts.pendingFonts()`. Waiting looks like the more honest
/// test and is not: with no face in the bundle the load falls through to the
/// device file system, which needs a plugin the test binding does not provide,
/// so the future never completes and the suite hangs for ten minutes instead of
/// failing in a second.
void main() {
  /// Maps the variant suffix google_fonts puts in a resolved family name onto
  /// the asset filename it looks for. Both come from the same table upstream:
  /// `Inter_600` is loaded from a file whose name ends `Inter-SemiBold`.
  const Map<String, String> faceForVariant = <String, String>{
    'regular': 'Inter-Regular.ttf',
    '500': 'Inter-Medium.ttf',
    '600': 'Inter-SemiBold.ttf',
    '700': 'Inter-Bold.ttf',
  };

  /// The faces the app is expected to carry.
  ///
  /// Four, though the scale only ever writes three weights. `AppTypography`
  /// builds `interTextTheme` from Material's 2021 base before `copyWith`
  /// replaces all fifteen styles, and the base uses a 500. Constructing a style
  /// is what queues its load, so the discarded styles are loaded all the same —
  /// the Medium face is not decoration, it is what start-up actually asks for.
  final Set<String> expectedFaces = faceForVariant.values.toSet();

  const String fontsDir = 'assets/fonts';

  test('the bundled faces are exactly the ones the app needs', () {
    final Set<String> onDisk = Directory(fontsDir)
        .listSync()
        .whereType<File>()
        .map((File f) => f.uri.pathSegments.last)
        .where((String name) => name.endsWith('.ttf'))
        .toSet();

    // Both directions. A missing face is a fallback font in production; a
    // surplus one is 320 KB of download for something nothing renders.
    expect(onDisk, expectedFaces);
  });

  testWidgets('every bundled face is declared, not just present on disk', (
    WidgetTester tester,
  ) async {
    // google_fonts finds a face by scanning the asset manifest for a filename
    // ending in `Inter-SemiBold`. A file sitting in the directory without the
    // directory being declared in pubspec is not in that manifest and is not
    // found — and nothing about the source tree looks wrong.
    final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
      rootBundle,
    );
    final Set<String> declared = manifest.listAssets().toSet();

    for (final String face in expectedFaces) {
      expect(
        declared,
        contains('$fontsDir/$face'),
        reason: '$face is on disk but not in the asset bundle',
      );
    }
  });

  testWidgets('the type scale resolves only to faces that are bundled', (
    WidgetTester tester,
  ) async {
    // The family google_fonts hands back is the variant it settled on —
    // `Inter_700`, not `Inter`. Reading it back is how the theme states which
    // file it will be painted from.
    final Set<String> families = <String>{};
    for (final Brightness brightness in Brightness.values) {
      final TextTheme scale = AppTypography.textTheme(brightness);
      for (final TextStyle? style in <TextStyle?>[
        scale.displayLarge,
        scale.displayMedium,
        scale.displaySmall,
        scale.headlineLarge,
        scale.headlineMedium,
        scale.headlineSmall,
        scale.titleLarge,
        scale.titleMedium,
        scale.titleSmall,
        scale.bodyLarge,
        scale.bodyMedium,
        scale.bodySmall,
        scale.labelLarge,
        scale.labelMedium,
        scale.labelSmall,
      ]) {
        final String? family = style?.fontFamily;
        if (family != null) families.add(family);
      }
    }

    expect(families, isNotEmpty);
    for (final String family in families) {
      expect(
        family,
        startsWith('Inter_'),
        reason: 'the scale should resolve to Inter, not the platform face',
      );
      final String variant = family.substring('Inter_'.length);
      expect(
        faceForVariant[variant],
        isNotNull,
        reason: 'the scale asks for Inter $variant, which is not bundled',
      );
    }
  });

  test('the Inter licence ships with the font', () {
    // The OFL requires the licence to travel with the binary. `bootstrap`
    // registers this file so it appears on the licences page in Settings.
    expect(File('$fontsDir/Inter-OFL.txt').existsSync(), isTrue);
    expect(
      File('lib/bootstrap.dart').readAsStringSync(),
      contains('assets/fonts/Inter-OFL.txt'),
      reason: 'the licence ships but is never surfaced',
    );
  });

  test('runtime fetching is turned off in the start-up sequence', () {
    // The point of bundling. If this line is ever dropped, everything above
    // still passes and the app silently goes back to downloading its type face
    // on first launch.
    final String bootstrap = File('lib/bootstrap.dart').readAsStringSync();
    expect(
      bootstrap,
      contains('GoogleFonts.config.allowRuntimeFetching = false'),
    );
  });

  testWidgets('the app theme carries the bundled scale', (
    WidgetTester tester,
  ) async {
    // `ThemeData` rebuilds the scale on the way in — resolving null colours,
    // applying the platform typography. This confirms the family survives that.
    for (final ThemeData theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
      expect(theme.textTheme.bodyMedium?.fontFamily, startsWith('Inter_'));
      expect(theme.textTheme.headlineSmall?.fontFamily, startsWith('Inter_'));
    }
  });
}
