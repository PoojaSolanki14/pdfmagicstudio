import 'package:flutter/material.dart';

import '../extensions/build_context_x.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The app's main call to action.
///
/// Owns its own busy state so callers never have to build a `Stack` with a
/// spinner over a disabled button. The label is kept in the tree while loading
/// (at zero opacity) so the button does not resize mid-press, which is the
/// thing that makes a loading button feel cheap.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.isEnabled = true,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isEnabled;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final bool active = isEnabled && !isLoading && onPressed != null;

    final Widget button = FilledButton(
      onPressed: active ? onPressed : null,
      child: _ButtonContent(label: label, icon: icon, isLoading: isLoading),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Secondary action — same metrics as [PrimaryButton], lower emphasis.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Widget button = OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      child: _ButtonContent(label: label, icon: icon, isLoading: isLoading),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Gradient call to action, reserved for premium surfaces so the gradient keeps
/// meaning something.
class GradientButton extends StatelessWidget {
  const GradientButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.isLoading = false,
    this.gradientColors = AppColors.premiumGradient,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final List<Color> gradientColors;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final bool active = !isLoading && onPressed != null;

    final Widget button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        gradient: LinearGradient(
          colors: active
              ? gradientColors
              : gradientColors
                    .map((Color c) => c.withValues(alpha: 0.45))
                    .toList(),
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: active
            ? <BoxShadow>[
                BoxShadow(
                  color: gradientColors.first.withValues(alpha: 0.32),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: active ? onPressed : null,
          borderRadius: AppRadii.rMd,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
            child: DefaultTextStyle.merge(
              style: context.texts.labelLarge!.copyWith(color: Colors.white),
              child: IconTheme.merge(
                data: const IconThemeData(color: Colors.white, size: 20),
                child: _ButtonContent(
                  label: label,
                  icon: icon,
                  isLoading: isLoading,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A full-width social sign-in button with a leading brand mark.
class SocialSignInButton extends StatelessWidget {
  const SocialSignInButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.iconColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.center,
          side: BorderSide(color: context.colors.outline),
        ),
        child: isLoading
            ? const _ButtonSpinner()
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 20,
                    color: iconColor ?? context.colors.onSurface,
                  ),
                  AppSpacing.hMd,
                  Text(label),
                ],
              ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.isLoading,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        // Kept in the tree so the button's intrinsic width does not change
        // when it enters the loading state.
        Opacity(
          opacity: isLoading ? 0 : 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 20),
                AppSpacing.hSm,
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        if (isLoading) const _ButtonSpinner(),
      ],
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        valueColor: AlwaysStoppedAnimation<Color>(
          DefaultTextStyle.of(context).style.color ?? context.colors.onPrimary,
        ),
      ),
    );
  }
}
