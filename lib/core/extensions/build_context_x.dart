import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Screen size buckets. Chosen against real device widths rather than round
/// numbers: 600 is the tablet break in Material's own guidance, 905 is where a
/// two-pane layout stops feeling cramped, and 1240 is a desktop-class window.
enum ScreenSize { compact, medium, expanded, large }

extension BuildContextX on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get texts => Theme.of(this).textTheme;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  MediaQueryData get media => MediaQuery.of(this);

  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => MediaQuery.sizeOf(this).width;

  double get screenHeight => MediaQuery.sizeOf(this).height;

  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  EdgeInsets get viewInsets => MediaQuery.viewInsetsOf(this);

  /// True when the software keyboard is covering part of the screen.
  bool get isKeyboardOpen => MediaQuery.viewInsetsOf(this).bottom > 0;

  /// Respects the OS "reduce motion" setting. Long or bouncy animations should
  /// check this and fall back to a cross-fade.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  ScreenSize get screen {
    final double width = MediaQuery.sizeOf(this).width;
    if (width < 600) return ScreenSize.compact;
    if (width < 905) return ScreenSize.medium;
    if (width < 1240) return ScreenSize.expanded;
    return ScreenSize.large;
  }

  bool get isCompact => screen == ScreenSize.compact;

  bool get isTablet => screen.index >= ScreenSize.medium.index;

  /// Picks a value for the current width bucket, falling back down the scale
  /// so only the cases that differ need to be supplied.
  T responsive<T>({required T compact, T? medium, T? expanded, T? large}) =>
      switch (screen) {
        ScreenSize.compact => compact,
        ScreenSize.medium => medium ?? compact,
        ScreenSize.expanded => expanded ?? medium ?? compact,
        ScreenSize.large => large ?? expanded ?? medium ?? compact,
      };

  /// Number of columns for the tool grid at the current width.
  int get toolGridColumns =>
      responsive<int>(compact: 2, medium: 3, expanded: 4, large: 5);

  /// Horizontal page gutter, widened on larger screens.
  EdgeInsets get pageGutter => EdgeInsets.symmetric(
    horizontal: responsive<double>(
      compact: AppSpacing.lg,
      medium: AppSpacing.xxl,
      expanded: AppSpacing.xxxl,
    ),
  );

  /// Caps content width so text does not stretch to 1200px on a tablet.
  double get contentMaxWidth => responsive<double>(
    compact: double.infinity,
    medium: 720,
    expanded: 880,
    large: 1080,
  );
}
