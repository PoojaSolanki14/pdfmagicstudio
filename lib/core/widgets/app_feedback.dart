import 'package:flutter/material.dart';

import '../error/failure.dart';
import '../extensions/build_context_x.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Snackbars, confirmations and bottom sheets, in one consistent style.
///
/// Everything here takes a `BuildContext` and returns synchronously or via a
/// future — no globals, so a widget test can pump and assert without a
/// navigator key.
abstract final class AppFeedback {
  /// Replaces any visible snackbar rather than queueing, so a burst of errors
  /// does not force the user to sit through a backlog.
  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color accent,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 4),
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          action: action,
          content: Row(
            children: <Widget>[
              Icon(icon, size: 20, color: accent),
              AppSpacing.hMd,
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  static void success(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.check_circle_rounded,
    accent: AppColors.successDark,
  );

  static void info(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.info_rounded,
    accent: AppColors.infoDark,
  );

  static void warning(BuildContext context, String message) => _show(
    context,
    message: message,
    icon: Icons.warning_amber_rounded,
    accent: AppColors.warningDark,
  );

  static void error(
    BuildContext context,
    String message, {
    VoidCallback? onRetry,
  }) => _show(
    context,
    message: message,
    icon: Icons.error_rounded,
    accent: AppColors.dangerDark,
    duration: const Duration(seconds: 6),
    action: onRetry == null
        ? null
        : SnackBarAction(label: 'Retry', onPressed: onRetry),
  );

  /// Shows a [Failure], adding a "Settings" shortcut when the only way forward
  /// is the OS settings page.
  static void failure(
    BuildContext context,
    Failure failure, {
    VoidCallback? onRetry,
    VoidCallback? onOpenSettings,
  }) {
    if (failure is CancelledFailure) return; // The user meant to do that.

    if (failure is PermissionFailure && failure.isPermanentlyDenied) {
      _show(
        context,
        message: failure.message,
        icon: Icons.lock_rounded,
        accent: AppColors.warningDark,
        duration: const Duration(seconds: 6),
        action: onOpenSettings == null
            ? null
            : SnackBarAction(label: 'Settings', onPressed: onOpenSettings),
      );
      return;
    }

    error(
      context,
      failure.message,
      onRetry: failure.isRetryable ? onRetry : null,
    );
  }

  /// Yes/no confirmation. Returns false when dismissed.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
    IconData? icon,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final Color accent = isDestructive
            ? dialogContext.colors.error
            : dialogContext.colors.primary;

        return AlertDialog(
          icon: icon == null
              ? null
              : Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(icon, color: accent),
                ),
          title: Text(title),
          content: Text(message),
          actionsAlignment: MainAxisAlignment.end,
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: isDestructive
                  ? FilledButton.styleFrom(
                      backgroundColor: dialogContext.colors.error,
                      foregroundColor: dialogContext.colors.onError,
                      minimumSize: const Size(88, 44),
                    )
                  : FilledButton.styleFrom(minimumSize: const Size(88, 44)),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  /// Modal sheet with the app's standard chrome, sized to its content and
  /// scrollable once it would exceed 85% of the viewport.
  static Future<T?> sheet<T>(
    BuildContext context, {
    required Widget child,
    String? title,
    bool isDismissible = true,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.sm,
                AppSpacing.xxl,
                AppSpacing.lg,
              ),
              child: Text(title, style: sheetContext.texts.headlineSmall),
            ),
          Flexible(child: child),
          SizedBox(height: MediaQuery.viewInsetsOf(sheetContext).bottom),
        ],
      ),
    ),
  );
}
