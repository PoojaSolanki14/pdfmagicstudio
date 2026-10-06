import 'package:flutter/material.dart';

/// Brand + semantic colour tokens for PDF Magic Studio.
///
/// Nothing in the app should hard-code a [Color] literal. Widgets read either
/// `Theme.of(context).colorScheme` (for M3 roles) or [AppColors] (for the
/// brand-specific tokens M3 has no role for, such as per-tool accents).
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Primary brand violet. Drives the M3 seed.
  static const Color brandViolet = Color(0xFF6C4DF6);
  static const Color brandVioletDark = Color(0xFF4B2FD1);
  static const Color brandVioletLight = Color(0xFF9B87FF);

  /// Secondary brand magenta, used for emphasis and premium surfaces.
  static const Color brandMagenta = Color(0xFFFF4D8D);
  static const Color brandCyan = Color(0xFF16C8E8);

  // ---------------------------------------------------------------------------
  // Semantic
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF17B26A);
  static const Color successDark = Color(0xFF3FD693);
  static const Color warning = Color(0xFFF79009);
  static const Color warningDark = Color(0xFFFDB022);

  /// Darker than it looks like it wants to be, and for a measurable reason:
  /// this colour is used in both directions — as error text on a light surface,
  /// and as the fill behind white text in an error snackbar. At the brighter
  /// `0xFFE5484D` it started from, both readings are 3.9:1, under the 4.5
  /// needed at body sizes. There is no shade that is bright in one role and
  /// legible in the other, so it is legible.
  static const Color danger = Color(0xFFC2343A);
  static const Color dangerDark = Color(0xFFFF6369);
  static const Color info = Color(0xFF2E90FA);
  static const Color infoDark = Color(0xFF62B0FF);

  // ---------------------------------------------------------------------------
  // Neutrals — light
  // ---------------------------------------------------------------------------

  static const Color lightBackground = Color(0xFFF7F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF1F1F8);
  static const Color lightOutline = Color(0xFFE2E2ED);
  static const Color lightTextPrimary = Color(0xFF14141F);
  static const Color lightTextSecondary = Color(0xFF5A5A72);
  static const Color lightTextTertiary = Color(0xFF8C8CA5);

  // ---------------------------------------------------------------------------
  // Neutrals — dark
  // ---------------------------------------------------------------------------

  static const Color darkBackground = Color(0xFF0D0D14);
  static const Color darkSurface = Color(0xFF16161F);
  static const Color darkSurfaceAlt = Color(0xFF1F1F2B);
  static const Color darkOutline = Color(0xFF2E2E3D);
  static const Color darkTextPrimary = Color(0xFFF4F4F8);
  static const Color darkTextSecondary = Color(0xFFB2B2C6);
  static const Color darkTextTertiary = Color(0xFF7C7C94);

  // ---------------------------------------------------------------------------
  // Tool accents
  //
  // Each PDF tool category owns an accent so the home grid reads as a system
  // rather than a wall of identical tiles. Values are chosen to hold contrast
  // against both the light and dark surface tokens above.
  // ---------------------------------------------------------------------------

  static const Color toolOrganise = Color(0xFF3B82F6);
  static const Color toolConvert = Color(0xFF8B5CF6);
  static const Color toolOptimise = Color(0xFF10B981);
  static const Color toolEdit = Color(0xFF06B6D4);
  static const Color toolSecurity = Color(0xFFEF4444);
  static const Color toolScan = Color(0xFF6366F1);
  static const Color toolAi = Color(0xFFEC4899);
  static const Color toolCloud = Color(0xFFF59E0B);

  /// Premium gradient used on paywall surfaces and the upgrade banner.
  ///
  /// Every stop carries white text at 4.5:1 or better, which is why the middle
  /// and end stops are darker than the obvious choice. The gradient this
  /// replaced ran to `0xFFFF4D8D`, and white on that is 3.15:1 — a label that
  /// looks fine to most people, is hard work in sunlight, and is the *purchase*
  /// button. Nothing said so: it is a gradient, so no colour pair in the theme
  /// was ever wrong to look at, and the contrast only exists once the label is
  /// painted over it.
  ///
  /// `test/core/accessibility_test.dart` recomputes the ratio at each stop.
  static const List<Color> premiumGradient = <Color>[
    Color(0xFF6C4DF6), // 5.25:1 against white
    Color(0xFF9333EA), // 5.38:1
    Color(0xFFDB2777), // 4.61:1
  ];

  /// The red the launcher icon is built from — the median of its outer edge,
  /// and the same value as `@color/ic_launcher_background` on Android.
  ///
  /// Deliberately *not* part of the UI palette. It exists so the notification
  /// shade can tint the status-bar glyph the colour of the icon the user tapped
  /// to get here; everything on screen is still [brandViolet]. The two differ
  /// because the icon does, which is a thing to resolve in artwork rather than
  /// by making one of them lie.
  static const Color launcherRed = Color(0xFFD0151B);

  /// Neutral gradient used behind the splash and onboarding illustrations.
  static const List<Color> brandGradient = <Color>[
    Color(0xFF6C4DF6),
    Color(0xFF16C8E8),
  ];
}
