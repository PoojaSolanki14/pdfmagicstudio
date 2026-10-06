import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';

import '../error/failure.dart';
import '../extensions/build_context_x.dart';
import '../theme/app_spacing.dart';
import 'app_buttons.dart';

/// Illustrated empty state.
///
/// Every list in the app uses this rather than an ad-hoc `Center(child: Text)`,
/// so "nothing here yet" always comes with a way forward.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    required this.icon,
    required this.title,
    super.key,
    this.message,
    this.actionLabel,
    this.onAction,
    this.accent,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Color tint = accent ?? context.colors.primary;

    // Scrollable rather than a bare Column: this widget is dropped into fixed
    // -height slivers, tab views and dialogs, and at large text scales its
    // natural height can exceed whatever box it was given. Overflowing would
    // paint the debug stripes over real UI; scrolling degrades quietly.
    // `shrinkWrap` keeps it sized to its content wherever space is ample.
    return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: compact ? 72 : 96,
                  height: compact ? 72 : 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint.withValues(alpha: 0.10),
                  ),
                  child: Icon(icon, size: compact ? 32 : 42, color: tint),
                ),
                AppSpacing.vXl,
                Text(
                  title,
                  style: context.texts.titleLarge,
                  textAlign: TextAlign.center,
                ),
                if (message != null) ...<Widget>[
                  AppSpacing.vSm,
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      message!,
                      style: context.texts.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                if (actionLabel != null && onAction != null) ...<Widget>[
                  AppSpacing.vXl,
                  PrimaryButton(
                    label: actionLabel!,
                    onPressed: onAction,
                    expand: false,
                  ),
                ],
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: AppMotion.normal)
        .moveY(
          begin: 12,
          end: 0,
          duration: AppMotion.normal,
          curve: AppMotion.emphasised,
        );
  }
}

/// Error state with a retry affordance when the failure is retryable.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    required this.failure,
    super.key,
    this.onRetry,
    this.compact = false,
  });

  final Failure failure;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool offline = failure is NetworkFailure;

    return EmptyStateView(
      icon: offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: offline ? 'You are offline' : 'Something went wrong',
      message: failure.message,
      accent: context.colors.error,
      compact: compact,
      actionLabel: onRetry != null && failure.isRetryable ? 'Try again' : null,
      onAction: onRetry,
    );
  }
}

/// Skeleton placeholder that mirrors the shape of the content it replaces.
///
/// Shimmering the real layout — rather than showing a centred spinner — is what
/// keeps a list from jumping when data arrives.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = AppRadii.rSm,
  });

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final bool dark = context.isDark;
    return Shimmer.fromColors(
      baseColor: dark
          ? context.colors.surfaceContainerHigh
          : context.colors.surfaceContainer,
      highlightColor: dark
          ? context.colors.surfaceContainerHighest
          : context.colors.surfaceContainerLowest,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: borderRadius,
        ),
      ),
    );
  }
}

/// A shimmering stand-in for one file row.
class FileTileSkeleton extends StatelessWidget {
  const FileTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          const ShimmerBox(width: 44, height: 54, borderRadius: AppRadii.rSm),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const ShimmerBox(height: 14),
                AppSpacing.vSm,
                ShimmerBox(height: 11, width: context.screenWidth * 0.3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen blocking progress, used while a job runs and the user must not
/// navigate away.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({
    required this.isVisible,
    required this.child,
    super.key,
    this.label,
    this.progress,
    this.onCancel,
  });

  final bool isVisible;
  final Widget child;
  final String? label;

  /// 0.0–1.0, or null for an indeterminate spinner.
  final double? progress;

  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        child,
        if (isVisible)
          Positioned.fill(
            child: ColoredBox(
              color: context.colors.scrim.withValues(alpha: 0.55),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: AppRadii.rXl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 4,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      if (label != null) ...<Widget>[
                        AppSpacing.vXl,
                        Text(
                          label!,
                          style: context.texts.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (progress != null) ...<Widget>[
                        AppSpacing.vXs,
                        Text(
                          '${(progress! * 100).round()}%',
                          style: context.texts.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (onCancel != null) ...<Widget>[
                        AppSpacing.vLg,
                        TextButton(
                          onPressed: onCancel,
                          child: const Text('Cancel'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ).animate().fadeIn(duration: AppMotion.fast),
      ],
    );
  }
}
