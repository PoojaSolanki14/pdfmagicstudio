import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/domain/compression.dart';

/// The four compression levels, as cards rather than a slider.
///
/// A slider would imply the levels differ only in degree. They do not: the
/// first leaves the document exactly as it is and the other three replace every
/// page with an image, and that is a difference in kind that a user has to be
/// able to see before they choose. Each card therefore carries its mechanism
/// and its likely result, and the lossless one is separated from the rest by a
/// divider that says which side of the line it sits on.
class CompressionLevelPicker extends StatelessWidget {
  const CompressionLevelPicker({
    required this.selected,
    required this.onSelected,
    super.key,
    this.lossyIsUnavailable = false,
  });

  final CompressionLevel selected;
  final ValueChanged<CompressionLevel> onSelected;

  /// Disables the three rebuilding levels — an encrypted document cannot be
  /// rendered, so offering them would be offering a button that fails.
  final bool lossyIsUnavailable;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _LevelCard(
          level: CompressionLevel.lossless,
          isSelected: selected == CompressionLevel.lossless,
          onTap: () => onSelected(CompressionLevel.lossless),
        ),
        AppSpacing.vLg,
        Row(
          children: <Widget>[
            Expanded(child: Divider(color: context.colors.outlineVariant)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                lossyIsUnavailable
                    ? 'Needs an unlocked document'
                    : 'Pages become images',
                style: context.texts.labelSmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(child: Divider(color: context.colors.outlineVariant)),
          ],
        ),
        AppSpacing.vLg,
        for (final CompressionLevel level in CompressionLevel.values)
          if (level.isLossy) ...<Widget>[
            _LevelCard(
              level: level,
              isSelected: selected == level,
              isDisabled: lossyIsUnavailable,
              onTap: lossyIsUnavailable ? null : () => onSelected(level),
            ),
            AppSpacing.vSm,
          ],
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.isSelected,
    required this.onTap,
    this.isDisabled = false,
  });

  final CompressionLevel level;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color border = isSelected
        ? context.colors.primary
        : context.colors.outlineVariant;

    return Opacity(
      opacity: isDisabled ? 0.45 : 1,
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
              border: Border.all(color: border, width: isSelected ? 2 : 1),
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
                          Text(level.label, style: context.texts.titleSmall),
                          if (level.isLossy) ...<Widget>[
                            AppSpacing.hSm,
                            Text(
                              '${level.dpi} dpi',
                              style: context.texts.labelSmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                      AppSpacing.vXxs,
                      Text(
                        level.detail,
                        style: context.texts.bodySmall?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      AppSpacing.vXs,
                      Text(
                        level.expectation,
                        style: context.texts.labelSmall?.copyWith(
                          color: context.colors.primary,
                        ),
                      ),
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
