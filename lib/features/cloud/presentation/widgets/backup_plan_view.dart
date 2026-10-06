import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/backup.dart';
import '../../domain/backup_run.dart';

/// What a pass is about to do, before it does it.
///
/// The point of showing this at all: a sync that starts the moment it is opened
/// gives the user no chance to notice it is about to push 900 MB over a cellular
/// connection. Three numbers and a list of exclusions is enough to decide, and
/// the plan is cheap to compute — it is two lists and a comparison, with no
/// network beyond the manifest that has already been fetched.
class BackupPlanView extends StatelessWidget {
  const BackupPlanView({required this.plan, super.key});

  final BackupPlan plan;

  @override
  Widget build(BuildContext context) {
    if (plan.isEmpty && plan.notableSkips.isEmpty) {
      return _Card(
        child: Row(
          children: <Widget>[
            Icon(
              Icons.check_circle_outline_rounded,
              color: context.colors.primary,
            ),
            AppSpacing.hLg,
            Expanded(
              child: Text(plan.describe(), style: context.texts.bodyMedium),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (plan.uploads.isNotEmpty)
                _PlanRow(
                  icon: Icons.cloud_upload_rounded,
                  label: '${plan.uploads.length} to back up',
                  detail: plan.bytesToUpload.asFileSize,
                ),
              if (plan.downloads.isNotEmpty)
                _PlanRow(
                  icon: Icons.cloud_download_rounded,
                  label: '${plan.downloads.length} to restore',
                  detail: plan.bytesToDownload.asFileSize,
                ),
              if (plan.metadataOnly.isNotEmpty)
                _PlanRow(
                  icon: Icons.sell_outlined,
                  label: '${plan.metadataOnly.length} to update',
                  // Named rather than sized: these transfer no document, and a
                  // row reading "0 B" beside two others in megabytes invites the
                  // reader to wonder what went wrong.
                  detail: 'Tags and favourites only',
                ),
            ],
          ),
        ),

        if (plan.notableSkips.isNotEmpty) ...<Widget>[
          AppSpacing.vLg,
          Text('Left out', style: context.texts.titleSmall),
          AppSpacing.vSm,
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final BackupTask task in plan.notableSkips)
                  _SkipRow(task: task),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The report a finished pass leaves behind.
class BackupSummaryView extends StatelessWidget {
  const BackupSummaryView({required this.run, super.key});

  final BackupRun run;

  @override
  Widget build(BuildContext context) {
    final BackupSummary summary = run.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Card(
          child: Row(
            children: <Widget>[
              Icon(
                summary.hasFailures
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline_rounded,
                color: summary.hasFailures
                    ? context.colors.error
                    : context.colors.primary,
              ),
              AppSpacing.hLg,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(summary.describe(), style: context.texts.titleSmall),
                    if (summary.bytesTransferred > 0) ...<Widget>[
                      AppSpacing.vXxs,
                      Text(
                        '${summary.bytesTransferred.asFileSize} transferred',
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

        // Named, not counted. "Three failed" tells someone they have lost
        // something without telling them what, and the one that failed is
        // usually the one they cared about.
        if (run.failures.isNotEmpty) ...<Widget>[
          AppSpacing.vLg,
          Text('What did not go', style: context.texts.titleSmall),
          AppSpacing.vSm,
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final BackupFailureNote note in run.failures)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          note.fileName,
                          style: context.texts.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          note.failure.message,
                          style: context.texts.bodySmall?.copyWith(
                            color: context.colors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.icon,
    required this.label,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
          AppSpacing.hMd,
          Expanded(child: Text(label, style: context.texts.bodyMedium)),
          Text(
            detail,
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkipRow extends StatelessWidget {
  const _SkipRow({required this.task});

  final BackupTask task;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              task.fileName,
              style: context.texts.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AppSpacing.hMd,
          Text(
            task.skipReason?.label ?? 'Skipped',
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: child,
    );
  }
}
