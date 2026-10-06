import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale for PDF Magic Studio.
///
/// Built on Inter — a UI face with a large x-height that stays legible at the
/// 11–13pt sizes a file manager needs for metadata rows.
///
/// The four weights this scale uses — 400, 500, 600 and 700 — are bundled under
/// `assets/fonts/`, and `bootstrap` turns `allowRuntimeFetching` off. Nothing
/// here touches the network: the face is in the binary, so the first frame is
/// already Inter rather than the platform font swapped out a moment later, and
/// the layout of every screen is the same on a phone that has never been
/// online. The cost is roughly 1.2 MB of assets, which is less than the two
/// frames of reflow it removes are worth.
///
/// A weight used here and not bundled is a start-up exception rather than a
/// silent fallback — deliberately, because a fallback face is invisible in
/// review and obvious in a screenshot from a user.
/// `test/core/theme/bundled_fonts_test.dart` catches it first.
abstract final class AppTypography {
  static const double _tight = -0.4;
  static const double _snug = -0.2;

  static TextTheme textTheme(Brightness brightness) {
    final TextTheme base = brightness == Brightness.dark
        ? Typography.material2021().white
        : Typography.material2021().black;

    return GoogleFonts.interTextTheme(base).copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 44,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 36,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
      ),
      displaySmall: GoogleFonts.inter(
        fontSize: 30,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      headlineLarge: GoogleFonts.inter(
        fontSize: 26,
        height: 1.22,
        fontWeight: FontWeight.w700,
        letterSpacing: _tight,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: _tight,
      ),
      headlineSmall: GoogleFonts.inter(
        fontSize: 19,
        height: 1.3,
        fontWeight: FontWeight.w600,
        letterSpacing: _snug,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 17,
        height: 1.35,
        fontWeight: FontWeight.w600,
        letterSpacing: _snug,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 15,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 13.5,
        height: 1.4,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15.5,
        height: 1.5,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12.5,
        height: 1.45,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );
  }

  /// Tabular figures for file sizes, page counts and progress readouts, so
  /// numbers do not jitter while they animate.
  static TextStyle tabular(TextStyle style) => style.copyWith(
    fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
  );
}
