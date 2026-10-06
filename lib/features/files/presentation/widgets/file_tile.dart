import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/library_file.dart';
import 'file_thumbnail.dart';

/// One document as a list row.
class FileListTile extends StatelessWidget {
  const FileListTile({
    required this.file,
    required this.onTap,
    super.key,
    this.onLongPress,
    this.onMore,
    this.isSelected = false,
    this.isSelectionMode = false,
  });

  final LibraryFile file;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMore;
  final bool isSelected;
  final bool isSelectionMode;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Opacity(
        // A record whose file has vanished stays visible but is clearly inert,
        // so the user can remove it deliberately instead of finding it gone.
        opacity: file.isMissing ? 0.5 : 1,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.pageGutter.left,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              if (isSelectionMode) ...<Widget>[
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected
                      ? context.colors.primary
                      : context.colors.outline,
                ),
                AppSpacing.hMd,
              ],
              FileThumbnail(file: file),
              AppSpacing.hLg,
              Expanded(child: _Details(file: file)),
              if (file.isFavourite)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: context.colors.secondary,
                  ),
                ),
              if (!isSelectionMode && onMore != null)
                IconButton(
                  onPressed: onMore,
                  icon: const Icon(Icons.more_vert_rounded),
                  tooltip: 'More actions',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.file});

  final LibraryFile file;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          file.title,
          style: context.texts.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        AppSpacing.vXxs,
        DefaultTextStyle.merge(
          style: context.texts.bodySmall!.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
          child: Row(
            children: <Widget>[
              if (file.isMissing)
                Flexible(
                  child: Text(
                    'File not found',
                    style: TextStyle(color: context.colors.error),
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              else ...<Widget>[
                Text(file.sizeBytes.asFileSize),
                if (file.pageCount != null) ...<Widget>[
                  const _Dot(),
                  Text(
                    '${file.pageCount} '
                    '${file.pageCount == 1 ? 'page' : 'pages'}',
                  ),
                ],
                const _Dot(),
                Flexible(
                  child: Text(
                    file.lastActivityAt.asRelativeLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (file.tags.isNotEmpty) ...<Widget>[
          AppSpacing.vXs,
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: file.tags
                .take(3)
                .map((String tag) => _TagChip(label: tag))
                .toList(),
          ),
        ],
      ],
    );
  }
}

/// One document as a grid card.
class FileGridCard extends StatelessWidget {
  const FileGridCard({
    required this.file,
    required this.onTap,
    super.key,
    this.onLongPress,
    this.isSelected = false,
    this.isSelectionMode = false,
  });

  final LibraryFile file;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isSelected;
  final bool isSelectionMode;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: AppRadii.rLg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(
              color: isSelected
                  ? context.colors.primary
                  : context.colors.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Opacity(
            opacity: file.isMissing ? 0.5 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: FileThumbnail(
                          file: file,
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      if (file.isFavourite)
                        Positioned(
                          top: AppSpacing.sm,
                          right: AppSpacing.sm,
                          child: _Badge(
                            icon: Icons.star_rounded,
                            color: context.colors.secondary,
                          ),
                        ),
                      if (isSelectionMode)
                        Positioned(
                          top: AppSpacing.sm,
                          left: AppSpacing.sm,
                          child: _Badge(
                            icon: isSelected
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: isSelected
                                ? context.colors.primary
                                : context.colors.outline,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        file.title,
                        style: context.texts.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppSpacing.vXxs,
                      Text(
                        file.isMissing
                            ? 'File not found'
                            : '${file.sizeBytes.asFileSize} · '
                                  '${file.lastActivityAt.asRelativeLabel}',
                        style: context.texts.bodySmall?.copyWith(
                          color: file.isMissing
                              ? context.colors.error
                              : context.colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.surface.withValues(alpha: 0.9),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rPill,
        color: context.colors.surfaceContainerHigh,
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: context.colors.onSurfaceVariant,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    child: Text('·'),
  );
}
