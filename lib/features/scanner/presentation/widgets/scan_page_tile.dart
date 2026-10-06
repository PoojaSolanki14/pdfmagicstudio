import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/scan_session.dart';

/// One captured page in the review grid.
///
/// Reads the image straight off disk rather than through the page raster
/// service: these are already images, not PDF pages, so there is nothing to
/// rasterise. `Image.file` with a cache size bounded to the tile keeps a
/// fifty-page session from decoding fifty full-resolution photos into memory.
class ScanPageTile extends StatelessWidget {
  const ScanPageTile({
    required this.page,
    required this.position,
    required this.onTap,
    super.key,
    this.isRendering = false,
  });

  final ScannedPage page;
  final int position;
  final VoidCallback onTap;

  /// True while a filter or rotation is being applied.
  final bool isRendering;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page $position, ${page.filter.label}',
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.rSm,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.rXs,
                        color: context.isDark
                            ? context.colors.surfaceContainerHigh
                            : Colors.white,
                        border: Border.all(
                          color: context.colors.outlineVariant,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: AppRadii.rXs,
                        child: Image.file(
                          page.file,
                          fit: BoxFit.contain,
                          // Decode at roughly tile resolution at 3x. Without
                          // this a grid of phone-camera captures is hundreds of
                          // megabytes of decoded bitmap.
                          cacheWidth: 360,
                          gaplessPlayback: true,
                          errorBuilder:
                              (BuildContext context, Object _, StackTrace? _) =>
                                  Center(
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 20,
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                        ),
                      ),
                    ),
                    if (isRendering)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.rXs,
                          color: context.colors.scrim.withValues(alpha: 0.4),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        ),
                      ),
                    if (page.filter != ScanFilter.original && !isRendering)
                      Positioned(
                        top: AppSpacing.xs,
                        right: AppSpacing.xs,
                        child: _FilterBadge(filter: page.filter),
                      ),
                  ],
                ),
              ),
              AppSpacing.vXs,
              Text(
                '$position',
                style: context.texts.labelSmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterBadge extends StatelessWidget {
  const _FilterBadge({required this.filter});

  final ScanFilter filter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rPill,
        color: context.colors.surface.withValues(alpha: 0.92),
      ),
      child: Text(
        filter.label,
        style: context.texts.labelSmall?.copyWith(
          fontSize: 9,
          color: context.colors.onSurfaceVariant,
        ),
      ),
    );
  }
}
