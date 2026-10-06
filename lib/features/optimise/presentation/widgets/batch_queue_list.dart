import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/extensions/formatting_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/batch_run.dart';

/// The queue, which is also the report.
///
/// The same list serves before, during and after a run: waiting, working,
/// done, failed. Swapping to a different presentation once the run finishes
/// would break the connection between the row a user watched and the row that
/// tells them what happened to it.
///
/// A failed row shows the reason inline rather than behind a tap. The single
/// most useful thing a batch can tell someone is *which* document failed and
/// why, and hiding that behind an expander turns a glance into fourteen taps.
class BatchQueueList extends StatelessWidget {
  const BatchQueueList({required this.run, super.key});

  final BatchRun run;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < run.items.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, color: context.colors.outlineVariant),
            _QueueRow(
              item: run.items[i],
              fraction: run.activeIndex == i ? run.activeFraction : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.item, required this.fraction});

  final BatchItem item;

  /// Progress within this document, when it is the one being worked on.
  final double? fraction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _StatusIcon(status: item.status),
          AppSpacing.hMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  item.source.displayName,
                  style: context.texts.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.vXxs,
                Text(
                  _subtitle,
                  style: context.texts.bodySmall?.copyWith(
                    color: item.status == BatchItemStatus.failed
                        ? context.colors.error
                        : context.colors.onSurfaceVariant,
                  ),
                ),
                if (fraction != null) ...<Widget>[
                  AppSpacing.vXs,
                  ClipRRect(
                    borderRadius: AppRadii.rPill,
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _subtitle => switch (item.status) {
    BatchItemStatus.waiting => item.source.sizeBytes.asFileSize,
    BatchItemStatus.running => 'Working…',
    BatchItemStatus.succeeded =>
      '${item.source.sizeBytes.asFileSize} → ${item.outputBytes.asFileSize}'
          ' (${PercentX.reduction(item.source.sizeBytes, item.outputBytes)})',
    BatchItemStatus.failed =>
      item.failure?.message ?? 'This document could not be processed.',
    BatchItemStatus.cancelled => 'Not run — the batch was stopped',
  };
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final BatchItemStatus status;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: switch (status) {
        BatchItemStatus.waiting => Icon(
          Icons.schedule_rounded,
          size: 20,
          color: context.colors.outline,
        ),
        BatchItemStatus.running => const Padding(
          padding: EdgeInsets.all(2),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        BatchItemStatus.succeeded => Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: context.colors.primary,
        ),
        BatchItemStatus.failed => Icon(
          Icons.error_rounded,
          size: 20,
          color: context.colors.error,
        ),
        BatchItemStatus.cancelled => Icon(
          Icons.remove_circle_outline_rounded,
          size: 20,
          color: context.colors.outline,
        ),
      },
    );
  }
}
