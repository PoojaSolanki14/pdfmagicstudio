import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/core/theme/app_theme.dart';

import '../support/app_fonts.dart';

export '../support/app_fonts.dart' show loadAppFonts;

/// Support for the golden suite.
///
/// A golden is a screenshot checked into the repository, and the only thing that
/// makes one useful is that it changes when — and *only* when — the rendering
/// changed. Two things in this app would otherwise break that, and both are
/// handled here.
///
/// **The fonts.** `flutter_test` renders text in a placeholder font unless
/// something loads a real one, so every golden would be a picture of boxes:
/// still a valid regression test, and one that could not catch a wrong weight, a
/// wrong size, or a line that wraps where it should not. [loadAppFonts]
/// registers the four files the app ships along with the icon font.
///
/// **The surface.** The layout has four width buckets and the two that matter on
/// a phone and a tablet look genuinely different — a different gutter, a
/// different number of grid columns, a rail instead of a bottom bar. A golden
/// taken at the test default of 800×600 sits in neither.
///
/// Goldens are tagged `golden` and excluded from the Linux CI job: text
/// rasterisation differs between platforms, so a file rendered on Windows fails
/// on Linux for reasons that have nothing to do with the change under review.
/// They are verified by a Windows job instead. See `dart_test.yaml`.

/// One width the app is expected to look right at.
///
/// Height is generous and fixed: what these compare is layout at a width, and a
/// height that varied per case would make two goldens differ for a reason the
/// file name does not explain.
enum GoldenDevice {
  /// A 6.1" phone, the width almost every user is on.
  phone(Size(390, 844), 'phone'),

  /// A 7"–8" tablet in portrait — the first width with a wider gutter and a
  /// third grid column.
  tablet(Size(834, 1112), 'tablet');

  const GoldenDevice(this.size, this.label);

  final Size size;
  final String label;
}

/// Pumps [child] on a fixed surface, in the real theme, and compares the result
/// against `goldens/<name>.png`.
///
/// [name] is the file name without its extension. The convention the suite
/// follows is `component.variant.device.brightness`, which sorts the two
/// brightnesses of one case next to each other in a directory listing and in a
/// review diff.
Future<void> expectGolden(
  WidgetTester tester,
  Widget child, {
  required String name,
  GoldenDevice device = GoldenDevice.phone,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  bool settle = true,
}) async {
  // The view, not `setSurfaceSize`. They are not the same lever and the
  // difference is silent: `setSurfaceSize` resizes what gets laid out, while
  // `MediaQuery` keeps reporting the *view's* size — so the widgets go on
  // choosing a three-column grid and a tablet gutter for a 390-point phone,
  // and then overflow inside a surface that really is 390 wide. Setting the
  // view moves both.
  //
  // A device pixel ratio of 1 keeps the recorded files the size of the layout
  // they describe. Nothing here is testing how a glyph looks at 3x.
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = device.size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
      // Inside the app, not around it. `WidgetsApp` builds its own
      // `MediaQuery` from the view, so a `MediaQuery` wrapped *outside*
      // `MaterialApp` is replaced before any of this app's widgets can read
      // it — and a text-scale golden taken that way is a duplicate of the
      // one beside it, which is exactly as convincing as a real one.
      builder: (BuildContext context, Widget? home) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: home!,
      ),
      home: child,
    ),
  );

  if (settle) {
    // Settle rather than advance a fixed amount of time. The entrance
    // animations here are `flutter_animate`'s, which start from a delayed
    // callback that a plain `pump(duration)` does not run — so pumping leaves
    // a fade-in at zero, and the golden is a photograph of an empty screen
    // that looks perfectly plausible in a directory listing.
    await tester.pumpAndSettle();
  } else {
    // For a case whose animation never ends — a shimmer — settling would sit
    // there until it timed out. Two fixed pumps instead, which lands the
    // repeating animation at the same phase on every run.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

/// Runs [body] for both brightnesses, naming each case after the one it is in.
///
/// Every component is checked in dark as well as light because that is where
/// this app's one shipped theme defect lived: a component sub-theme carrying a
/// colourless style, legible in one brightness and invisible in the other. A
/// golden in a single brightness would have missed it exactly as the widget
/// tests did.
void forEachBrightness(
  void Function(Brightness brightness, String suffix) body,
) {
  for (final Brightness brightness in Brightness.values) {
    body(brightness, brightness == Brightness.light ? 'light' : 'dark');
  }
}
