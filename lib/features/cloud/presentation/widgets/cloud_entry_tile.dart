import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/cloud_entry.dart';

/// One row of a remote folder.
///
/// **An unsupported file is greyed out, not hidden.** A user who can see a
/// `.zip` in Drive on their laptop and cannot see it here has to work out
/// whether the app is filtering it or failing to list it. Showing it, dimmed,
/// with the reason, answers that in one glance and costs one row.
class CloudEntryTile extends StatelessWidget {
  const CloudEntryTile({
    required this.entry,
    required this.onTap,
    super.key,
    this.isImporting = false,
    this.progress,
    this.isImported = false,
  });

  final CloudEntry entry;

  /// Null for a row that cannot be acted on.
  final VoidCallback? onTap;

  final bool isImporting;

  /// 0–1, or null for a transfer whose size the provider did not report.
  final double? progress;

  /// Already downloaded into the library.
  final bool isImported;

  @override
  Widget build(BuildContext context) {
    final bool isActionable = onTap != null && !isImporting;

    return Opacity(
      opacity: entry.isFolder || entry.isImportable ? 1 : 0.5,
      child: ListTile(
        onTap: isActionable ? onTap : null,
        leading: _Leading(entry: entry),
        title: Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.bodyLarge,
        ),
        subtitle: isImporting
            ? _ImportProgress(progress: progress)
            : Text(
                _subtitleFor(entry, isImported: isImported),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
        trailing: _Trailing(
          entry: entry,
          isImporting: isImporting,
          isImported: isImported,
        ),
      ),
    );
  }

  static String _subtitleFor(CloudEntry entry, {required bool isImported}) {
    if (entry.isFolder) return 'Folder';

    if (!entry.isImportable) {
      return entry.extension.isEmpty
          ? 'This app cannot open this kind of file'
          : 'This app cannot open a .${entry.extension} file';
    }

    final List<String> parts = <String>[
      if (isImported)
        'Already in your library'
      else if (entry.exportsAsPdf)
        // Naming the mechanism rather than the outcome: someone importing a
        // Doc and finding a PDF should have been told, once, why.
        'Google document — imported as a PDF'
      else
        entry.extension.toUpperCase(),
      if (entry.hasKnownSize) entry.sizeBytes.asFileSize,
      if (entry.remoteModifiedAt != null) entry.remoteModifiedAt!.asDateLabel,
    ];

    return parts.join(' · ');
  }
}

class _Leading extends StatelessWidget {
  const _Leading({required this.entry});

  final CloudEntry entry;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color tint) = switch (entry) {
      _ when entry.isFolder => (Icons.folder_rounded, context.colors.secondary),
      _ when entry.exportsAsPdf => (
        Icons.article_rounded,
        context.colors.tertiary,
      ),
      _ when entry.isPdf => (
        Icons.picture_as_pdf_rounded,
        context.colors.primary,
      ),
      _ when entry.isImportable => (
        Icons.insert_drive_file_rounded,
        context.colors.primary,
      ),
      _ => (Icons.block_rounded, context.colors.onSurfaceVariant),
    };

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: AppRadii.rSm,
        color: tint.withValues(alpha: 0.12),
      ),
      child: Icon(icon, size: 20, color: tint),
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({
    required this.entry,
    required this.isImporting,
    required this.isImported,
  });

  final CloudEntry entry;
  final bool isImporting;
  final bool isImported;

  @override
  Widget build(BuildContext context) {
    if (entry.isFolder) {
      return Icon(
        Icons.chevron_right_rounded,
        color: context.colors.onSurfaceVariant,
      );
    }
    if (isImporting) {
      return const SizedBox(width: 24, height: 24);
    }
    if (isImported) {
      return Icon(Icons.check_circle_rounded, color: context.colors.primary);
    }
    if (!entry.isImportable) {
      return const SizedBox.shrink();
    }
    return Icon(Icons.download_rounded, color: context.colors.onSurfaceVariant);
  }
}

class _ImportProgress extends StatelessWidget {
  const _ImportProgress({required this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppSpacing.vXxs,
        LinearProgressIndicator(
          value: progress,
          minHeight: 3,
          borderRadius: AppRadii.rPill,
        ),
        AppSpacing.vXxs,
        Text(
          progress == null
              ? 'Downloading'
              : 'Downloading · ${progress!.asPercent}',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
