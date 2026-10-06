import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/presentation/widgets/source_picker.dart';
import '../domain/batch_operation.dart';
import '../domain/batch_run.dart';
import '../providers/batch_providers.dart';
import 'widgets/batch_operation_editor.dart';
import 'widgets/batch_queue_list.dart';

/// Applies one operation to many documents.
///
/// **Why this screen does not use `ToolScaffold`.** Every other tool has one
/// outcome, which is why the shared chrome can own a progress overlay and a
/// single result sheet. A batch has an outcome *per document*, and that list is
/// the entire value of the tool: which twelve worked, which two did not, and
/// why. A modal overlay would hide the one thing the user is watching, and a
/// success sheet would have to collapse fourteen answers into one. So the queue
/// stays on screen throughout and becomes the report when the run ends.
class BatchScreen extends ConsumerStatefulWidget {
  const BatchScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends ConsumerState<BatchScreen> {
  BatchOperation _operation = BatchOperation.defaultFor(
    BatchOperationKind.compress,
  );

  @override
  void initState() {
    super.initState();
    // A previous visit's results must not greet the user as though they had
    // just run. Deferred because a provider cannot be written during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(batchRunProvider.notifier).clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final BatchRun run = ref.watch(batchRunProvider);
    final String? invalid = _operation.validate();

    return PopScope<void>(
      canPop: !run.isRunning,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop && run.isRunning) {
          AppFeedback.info(
            context,
            'The run is still going. Stop it first if you need to leave.',
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.tool.label),
          actions: <Widget>[
            if (!run.isEmpty && !run.isRunning)
              TextButton(
                onPressed: () => ref.read(batchRunProvider.notifier).clear(),
                child: const Text('Clear'),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: run.isEmpty
                    ? _EmptyQueue(tool: widget.tool, onChoose: _chooseDocuments)
                    : _Queue(
                        run: run,
                        operation: _operation,
                        onOperationChanged: (BatchOperation next) =>
                            setState(() => _operation = next),
                        onAdd: _chooseDocuments,
                      ),
              ),
              if (!run.isEmpty)
                _BatchActionBar(
                  run: run,
                  invalidReason: invalid,
                  onRun: invalid == null ? _run : null,
                  onStop: () =>
                      ref.read(batchRunProvider.notifier).requestStop(),
                  onRunAgain: () =>
                      ref.read(batchRunProvider.notifier).resetResults(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseDocuments() async {
    final BatchRun run = ref.read(batchRunProvider);
    final List<SourceDocument> picked = await SourcePickerSheet.pick(
      context,
      ref,
      allowMultiple: true,
      // One is enough: adding a single document to a queue that already has
      // six is an ordinary thing to want.
      minimumSelection: 1,
      excludePaths: run.items.map((BatchItem i) => i.source.path).toSet(),
    );
    if (picked.isEmpty) return;

    ref.read(batchRunProvider.notifier).setQueue(<SourceDocument>[
      ...run.items.map((BatchItem i) => i.source),
      ...picked,
    ]);
  }

  Future<void> _run() async {
    final BatchRun finished = await ref
        .read(batchRunProvider.notifier)
        .run(_operation);

    if (!mounted || !finished.hasFinished) return;
    if (finished.failedCount > 0) {
      AppFeedback.warning(context, finished.describeOutcome());
    } else {
      AppFeedback.success(context, finished.describeOutcome());
    }
  }
}

class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue({required this.tool, required this.onChoose});

  final PdfTool tool;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: tool.icon,
    title: tool.label,
    message:
        'Choose several documents and run one operation across all of them. '
        'Each one is processed in turn, and a document that fails does not '
        'stop the rest.',
    accent: tool.accent,
    actionLabel: 'Choose documents',
    onAction: onChoose,
  );
}

class _Queue extends StatelessWidget {
  const _Queue({
    required this.run,
    required this.operation,
    required this.onOperationChanged,
    required this.onAdd,
  });

  final BatchRun run;
  final BatchOperation operation;
  final ValueChanged<BatchOperation> onOperationChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The configuration disappears once a run has finished: at that
              // point the screen is a report, and controls that no longer
              // affect anything would invite the user to change them and
              // wonder why nothing happened.
              if (!run.hasFinished) ...<Widget>[
                BatchOperationEditor(
                  operation: operation,
                  isEnabled: !run.isRunning,
                  onChanged: onOperationChanged,
                ),
                AppSpacing.vXxl,
              ],

              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      run.hasFinished
                          ? run.describeOutcome()
                          : '${run.total} '
                                '${run.total == 1 ? 'document' : 'documents'}',
                      style: context.texts.titleSmall,
                    ),
                  ),
                  if (!run.isRunning && !run.hasFinished)
                    TextButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                ],
              ),
              AppSpacing.vSm,
              BatchQueueList(run: run),

              if (run.hasFinished && run.succeededCount > 0) ...<Widget>[
                AppSpacing.vXl,
                _SizeSummary(run: run),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What the run did to the total size on disk.
///
/// Shown for every operation rather than only for compression, because a
/// watermark or a password changes the size too and a user who has just
/// rewritten fourteen documents is entitled to know by how much.
class _SizeSummary extends StatelessWidget {
  const _SizeSummary({required this.run});

  final BatchRun run;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text('Total size', style: context.texts.bodyMedium),
          Text(
            '${run.sourceBytes.asFileSize} → ${run.outputBytes.asFileSize} '
            '(${PercentX.reduction(run.sourceBytes, run.outputBytes)})',
            style: context.texts.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The docked bar: run, stop, or start over.
class _BatchActionBar extends StatelessWidget {
  const _BatchActionBar({
    required this.run,
    required this.invalidReason,
    required this.onRun,
    required this.onStop,
    required this.onRunAgain,
  });

  final BatchRun run;
  final String? invalidReason;
  final VoidCallback? onRun;
  final VoidCallback onStop;
  final VoidCallback onRunAgain;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (run.isRunning) ...<Widget>[
                  LinearProgressIndicator(value: run.fraction),
                  AppSpacing.vSm,
                  Text(
                    run.isStopping
                        ? 'Stopping after this document — a half-written PDF '
                              'would be no use to anyone'
                        : 'Document ${run.finishedCount + 1} of ${run.total}',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.vSm,
                  SecondaryButton(
                    label: 'Stop',
                    icon: Icons.stop_rounded,
                    onPressed: run.isStopping ? null : onStop,
                  ),
                ] else if (run.hasFinished) ...<Widget>[
                  PrimaryButton(
                    label: 'Run again',
                    icon: Icons.refresh_rounded,
                    onPressed: onRunAgain,
                  ),
                ] else ...<Widget>[
                  if (invalidReason != null) ...<Widget>[
                    Text(
                      invalidReason!,
                      style: context.texts.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    AppSpacing.vSm,
                  ],
                  PrimaryButton(
                    label:
                        'Run on ${run.total} '
                        '${run.total == 1 ? 'document' : 'documents'}',
                    icon: Icons.play_arrow_rounded,
                    onPressed: onRun,
                    isEnabled: onRun != null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
