import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';

/// One option in a [ChoiceCardList].
@immutable
class ChoiceOption<T> {
  const ChoiceOption({
    required this.value,
    required this.label,
    this.detail,
    this.badge,
    this.isEnabled = true,
    this.disabledReason,
  });

  final T value;
  final String label;

  /// What choosing this actually does, in mechanism terms. The whole point of
  /// cards over a dropdown: a name alone does not let anyone choose.
  final String? detail;

  /// A short qualifier shown beside the label — a dpi figure, a file extension.
  final String? badge;

  final bool isEnabled;

  /// Shown in place of [detail] when disabled, so a greyed-out row explains
  /// itself rather than leaving the user to guess.
  final String? disabledReason;
}

/// A vertical list of radio cards.
///
/// The same shape as `CompressionLevelPicker`, generalised because the convert
/// tools need it four times over — format, resolution, layout mode, target — and
/// four near-copies would drift. The reasoning that made it cards there holds
/// here too: these choices differ in *kind*, not degree. JPEG versus PNG and
/// reading-order versus preserved-layout are both decisions a user cannot make
/// from a name, so each card carries what it does.
class ChoiceCardList<T> extends StatelessWidget {
  const ChoiceCardList({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
    this.isCompact = false,
  });

  final List<ChoiceOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Drops the detail line, for a choice where the labels are self-explanatory
  /// and three paragraphs of explanation would be noise.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < options.length; i++) ...<Widget>[
          _ChoiceCard<T>(
            option: options[i],
            isSelected: options[i].value == selected,
            isCompact: isCompact,
            onTap: options[i].isEnabled
                ? () => onSelected(options[i].value)
                : null,
          ),
          if (i < options.length - 1) AppSpacing.vSm,
        ],
      ],
    );
  }
}

class _ChoiceCard<T> extends StatelessWidget {
  const _ChoiceCard({
    required this.option,
    required this.isSelected,
    required this.isCompact,
    required this.onTap,
  });

  final ChoiceOption<T> option;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool disabled = !option.isEnabled;
    final String? detail = disabled
        ? (option.disabledReason ?? option.detail)
        : option.detail;

    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: Material(
        color: isSelected
            ? context.colors.primary.withValues(alpha: 0.08)
            : context.colors.surfaceContainerLow,
        borderRadius: AppRadii.rMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.rMd,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              border: Border.all(
                color: isSelected
                    ? context.colors.primary
                    : context.colors.outlineVariant,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isSelected
                      ? context.colors.primary
                      : context.colors.outline,
                ),
                AppSpacing.hMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              option.label,
                              style: context.texts.titleSmall,
                            ),
                          ),
                          if (option.badge != null) ...<Widget>[
                            AppSpacing.hSm,
                            Text(
                              option.badge!,
                              style: context.texts.labelSmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (!isCompact && detail != null) ...<Widget>[
                        AppSpacing.vXxs,
                        Text(
                          detail,
                          style: context.texts.bodySmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A boxed notice stating what an operation costs before it is run.
///
/// The convert tools need this repeatedly — text formatting that will not
/// survive, images that stop being text, a file leaving the device — and the
/// compress screen already established the pattern. Generalised rather than
/// copied so all of them read as the same kind of statement.
class ToolNotice extends StatelessWidget {
  const ToolNotice({
    required this.icon,
    required this.message,
    super.key,
    this.isWarning = false,
  });

  final IconData icon;
  final String message;

  /// Tints the box towards the error colour. For a notice about something being
  /// *lost*, as opposed to one about how a thing works.
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: isWarning
            ? context.colors.errorContainer.withValues(alpha: 0.35)
            : context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: context.colors.onSurfaceVariant),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              message,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
