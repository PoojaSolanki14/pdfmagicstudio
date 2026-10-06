import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/domain/page_overlay.dart';

/// The nine positions on a page, as a page-shaped grid.
///
/// A dropdown listing "Top left, top centre, top right…" would be shorter to
/// build and worse to use: the answer to "where should this go" is spatial, and
/// a grid shaped like the page answers it without reading.
class AnchorPicker extends StatelessWidget {
  const AnchorPicker({
    required this.anchor,
    required this.onChanged,
    super.key,
    this.label = 'Position',
    this.allowed = OverlayAnchor.values,
  });

  final OverlayAnchor anchor;
  final ValueChanged<OverlayAnchor> onChanged;
  final String label;

  /// Lets a tool offer only the positions that make sense for it — running text
  /// belongs in a margin, not in the middle of the page.
  final List<OverlayAnchor> allowed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: context.texts.titleSmall),
            Text(
              anchor.label,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        AppSpacing.vSm,
        Center(
          child: SizedBox(
            width: 132,
            child: AspectRatio(
              aspectRatio: 0.78,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadii.rSm,
                  color: context.colors.surfaceContainerLow,
                  border: Border.all(color: context.colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: GridView.count(
                    crossAxisCount: 3,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.xs,
                    crossAxisSpacing: AppSpacing.xs,
                    children: <Widget>[
                      for (final OverlayAnchor option in OverlayAnchor.values)
                        _Cell(
                          option: option,
                          isSelected: option == anchor,
                          isEnabled: allowed.contains(option),
                          onTap: () => onChanged(option),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.option,
    required this.isSelected,
    required this.isEnabled,
    required this.onTap,
  });

  final OverlayAnchor option;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: option.label,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: AppRadii.rXs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.rXs,
            color: isSelected
                ? context.colors.primary
                : context.colors.surfaceContainerHighest.withValues(
                    alpha: isEnabled ? 1 : 0.35,
                  ),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? context.colors.onPrimary
                    : context.colors.outline.withValues(
                        alpha: isEnabled ? 1 : 0.3,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
