import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/library_file.dart';

/// Page-one preview for a document.
///
/// Falls back through three states, because all three genuinely occur: a
/// rendered thumbnail, a type badge while one is still being generated (or for
/// a file that cannot be rendered), and a lock for an encrypted document whose
/// first page cannot be rasterised without the password.
class FileThumbnail extends StatelessWidget {
  const FileThumbnail({
    required this.file,
    super.key,
    this.width = 44,
    this.height = 56,
    this.borderRadius = AppRadii.rSm,
  });

  final LibraryFile file;
  final double width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.surfaceContainer,
            border: Border.all(color: context.colors.outlineVariant),
            borderRadius: borderRadius,
          ),
          child: _content(context),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    if (file.isEncrypted) {
      return _Placeholder(file: file, icon: Icons.lock_rounded);
    }

    final String? path = file.thumbnailPath;
    if (path == null) return _Placeholder(file: file);

    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: width,
      height: height,
      // The cache is keyed by path, and a regenerated thumbnail reuses its
      // path, so decoding at the display size keeps memory bounded on a long
      // list without stale-image risk.
      cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
      filterQuality: FilterQuality.medium,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          _Placeholder(file: file),
      frameBuilder:
          (
            BuildContext context,
            Widget child,
            int? frame,
            bool wasSynchronouslyLoaded,
          ) {
            if (wasSynchronouslyLoaded || frame != null) {
              return AnimatedOpacity(
                opacity: 1,
                duration: AppMotion.fast,
                child: child,
              );
            }
            return _Placeholder(file: file);
          },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.file, this.icon});

  final LibraryFile file;
  final IconData? icon;

  /// A stable accent per file type, so a list of mixed formats is scannable.
  Color get _accent => switch (file.extension) {
    'pdf' => AppColors.danger,
    'doc' || 'docx' || 'rtf' => AppColors.info,
    'xls' || 'xlsx' => AppColors.success,
    'ppt' || 'pptx' => AppColors.warning,
    'jpg' || 'jpeg' || 'png' || 'webp' || 'heic' => AppColors.toolConvert,
    _ => AppColors.toolOrganise,
  };

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _accent.withValues(alpha: 0.10),
      child: Center(
        child: icon != null
            ? Icon(icon, size: 18, color: _accent)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Text(
                    file.fileName.extensionLabel,
                    style: context.texts.labelSmall?.copyWith(
                      color: _accent,
                      fontSize: 9,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
