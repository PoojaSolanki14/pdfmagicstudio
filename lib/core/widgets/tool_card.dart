import 'package:flutter/material.dart';

import '../constants/pdf_tool_catalog.dart';
import '../extensions/build_context_x.dart';
import '../theme/app_spacing.dart';

/// Square tile used in the home dashboard's quick-access grid.
class ToolGridCard extends StatelessWidget {
  const ToolGridCard({
    required this.tool,
    required this.onTap,
    super.key,
    this.showPremiumBadge = true,
  });

  final PdfTool tool;
  final VoidCallback onTap;
  final bool showPremiumBadge;

  @override
  Widget build(BuildContext context) {
    final Color accent = tool.accent;

    // `button: true` only; the label is left to the Text children so the card
    // is announced once rather than twice.
    return Semantics(
      button: true,
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadii.rLg,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadii.rLg,
              border: Border.all(color: context.colors.outlineVariant),
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rMd,
                        color: accent.withValues(alpha: 0.12),
                      ),
                      child: Icon(tool.icon, color: accent, size: 22),
                    ),
                    const Spacer(),
                    if (showPremiumBadge && tool.isPremium) const _ProBadge(),
                  ],
                ),
                const Spacer(),
                Text(
                  tool.label,
                  style: context.texts.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  tool.description,
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact circular shortcut used in the horizontally-scrolling quick row.
class ToolQuickAction extends StatelessWidget {
  const ToolQuickAction({required this.tool, required this.onTap, super.key});

  final PdfTool tool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tool.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rMd,
        child: SizedBox(
          width: 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tool.accent.withValues(alpha: 0.12),
                  ),
                  child: Icon(tool.icon, color: tool.accent, size: 24),
                ),
                AppSpacing.vSm,
                Text(
                  tool.label,
                  style: context.texts.labelSmall,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width row used in the Tools tab's category sections.
class ToolListTile extends StatelessWidget {
  const ToolListTile({required this.tool, required this.onTap, super.key});

  final PdfTool tool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          color: tool.accent.withValues(alpha: 0.12),
        ),
        child: Icon(tool.icon, color: tool.accent, size: 22),
      ),
      title: Row(
        children: <Widget>[
          Flexible(child: Text(tool.label, overflow: TextOverflow.ellipsis)),
          if (tool.isPremium) ...<Widget>[AppSpacing.hSm, const _ProBadge()],
        ],
      ),
      subtitle: Text(
        tool.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: context.colors.onSurfaceVariant,
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rPill,
        color: context.colors.secondary.withValues(alpha: 0.14),
      ),
      child: Text(
        'PRO',
        style: context.texts.labelSmall?.copyWith(
          color: context.colors.secondary,
          fontSize: 9.5,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
