import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../convert/presentation/widgets/choice_cards.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../domain/ai_repository.dart';
import '../domain/ai_task.dart';
import '../providers/ai_providers.dart';
import 'widgets/ai_notices.dart';

/// The four AI tools that answer once rather than converse.
///
/// One screen for all of them, resolved from the route's tool id, because they
/// differ in exactly three respects — what options they take, what the answer
/// looks like, and one paragraph of explanation — and all three come off
/// [AiTask]. Four near-identical screens would be four places to fix the same
/// bug, which is the reasoning `OfficeConvertScreen` used for its four.
class AiTaskScreen extends ConsumerStatefulWidget {
  const AiTaskScreen({required this.tool, required this.task, super.key});

  final PdfTool tool;
  final AiTask task;

  @override
  ConsumerState<AiTaskScreen> createState() => _AiTaskScreenState();
}

class _AiTaskScreenState extends ConsumerState<AiTaskScreen>
    with SingleSourceToolState<AiTaskScreen> {
  AiTaskRequest _request = const AiTaskRequest(task: AiTask.summarise);

  @override
  void initState() {
    super.initState();
    _request = AiTaskRequest(task: widget.task);
    // A previous visit's result must not greet the user here. Gated on
    // availability because the controller reads bootstrap-supplied services a
    // build without a gateway never resolves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(aiServiceAvailableProvider)) return;
      ref.read(aiTaskProvider.notifier).setSource(null);
    });
  }

  @override
  void onSourceChanged(SourceDocument? source) {
    ref.read(aiTaskProvider.notifier).setSource(source);
    setState(() {});
  }

  AiTask get _task => widget.task;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(aiServiceAvailableProvider)) {
      return AiUnavailableScreen(tool: widget.tool, alternative: _alternative);
    }

    final AiTaskState state = ref.watch(aiTaskProvider);

    return PopScope<void>(
      canPop: !state.isBusy,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop) {
          AppFeedback.info(
            context,
            'This is still running. It will not take long.',
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.tool.label),
          actions: <Widget>[
            if (state.hasFinished && !state.isBusy)
              TextButton(
                onPressed: ref.read(aiTaskProvider.notifier).clearResult,
                child: const Text('Done'),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(child: _body(state)),
              if (hasSource && !state.session.hasNoText)
                _ActionBar(
                  task: _task,
                  state: state,
                  onRun: () => unawaited(
                    ref.read(aiTaskProvider.notifier).run(_request),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(AiTaskState state) {
    if (!hasSource) {
      return _Intro(tool: widget.tool, task: _task, onChoose: chooseSource);
    }

    if (state.session.hasNoText) return AiNoTextView(tool: widget.tool);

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
              ToolSourceHeader(source: source!, onChange: chooseSource),

              if (state.failure != null) ...<Widget>[
                AppSpacing.vXl,
                ToolNotice(
                  icon: Icons.error_outline_rounded,
                  isWarning: true,
                  message: state.failure!.message,
                ),
              ],

              if (state.output case final AiTaskOutput output) ...<Widget>[
                AppSpacing.vXl,
                _Result(output: output, onShare: () => _share(output)),
              ] else ...<Widget>[
                // The options disappear once a result is on screen: at that
                // point the screen is a report, and controls that no longer
                // affect anything invite the user to change them and wonder why
                // nothing happened. `BatchScreen` does the same.
                AppSpacing.vXl,
                _Options(
                  request: _request,
                  isEnabled: !state.isBusy,
                  onChanged: (AiTaskRequest next) =>
                      setState(() => _request = next),
                ),
                AppSpacing.vXxl,
                AiLimitationNotice(task: _task),
                AppSpacing.vMd,
                const AiNetworkNotice(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _share(AiTaskOutput output) async {
    if (output.hasFiles) {
      await ref.read(shareServiceProvider).shareFiles(output.files);
      return;
    }
    await Clipboard.setData(ClipboardData(text: output.text));
    if (!mounted) return;
    AppFeedback.success(context, 'Copied');
  }

  /// The nearest on-device tool, per task. Named on the unavailable screen.
  String get _alternative => switch (_task) {
    AiTask.summarise =>
      'PDF to Text runs on this device and gives you the whole document to '
          'read and search yourself. It will not shorten it for you.',
    AiTask.translate =>
      'PDF to Text runs on this device and produces a .txt you can paste into '
          'whichever translator you already trust.',
    AiTask.study =>
      'There is no on-device equivalent for this one. OCR and PDF to Text will '
          'at least get the words out so you can work from them.',
    AiTask.tables =>
      'PDF to Text with "Keep the layout" runs on this device and preserves '
          'column alignment with spaces, which pastes into a spreadsheet '
          'reasonably well.',
    AiTask.chat =>
      'PDF to Text runs on this device and gives you every word to search '
          'yourself.',
  };
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.tool,
    required this.task,
    required this.onChoose,
  });

  final PdfTool tool;
  final AiTask task;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              EmptyStateView(
                icon: tool.icon,
                title: tool.label,
                message: task.detail,
                accent: tool.accent,
                actionLabel: 'Choose a document',
                onAction: onChoose,
              ),
              AppSpacing.vXl,
              AiLimitationNotice(task: task),
              AppSpacing.vMd,
              const AiNetworkNotice(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The per-task options, and nothing for the tasks that have none.
class _Options extends StatelessWidget {
  const _Options({
    required this.request,
    required this.isEnabled,
    required this.onChanged,
  });

  final AiTaskRequest request;
  final bool isEnabled;
  final ValueChanged<AiTaskRequest> onChanged;

  @override
  Widget build(BuildContext context) => switch (request.task) {
    AiTask.summarise => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('How much detail', style: context.texts.titleSmall),
        AppSpacing.vSm,
        ChoiceCardList<SummaryLength>(
          selected: request.summaryLength,
          options: <ChoiceOption<SummaryLength>>[
            for (final SummaryLength length in SummaryLength.values)
              ChoiceOption<SummaryLength>(
                value: length,
                label: length.label,
                detail: length.detail,
                isEnabled: isEnabled,
              ),
          ],
          onSelected: (SummaryLength length) => onChanged(
            AiTaskRequest(task: request.task, summaryLength: length),
          ),
        ),
      ],
    ),

    AiTask.translate => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Into', style: context.texts.titleSmall),
        AppSpacing.vSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final TranslationLanguage language
                in TranslationLanguage.values)
              ChoiceChip(
                label: Text(language.label),
                selected: request.language == language,
                onSelected: isEnabled
                    ? (_) => onChanged(
                        AiTaskRequest(task: request.task, language: language),
                      )
                    : null,
              ),
          ],
        ),
      ],
    ),

    AiTask.study => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('How many cards', style: context.texts.titleSmall),
        AppSpacing.vSm,
        Slider(
          value: request.cardCount.toDouble(),
          min: 5,
          max: 50,
          divisions: 9,
          label: '${request.cardCount}',
          onChanged: isEnabled
              ? (double value) => onChanged(
                  AiTaskRequest(task: request.task, cardCount: value.round()),
                )
              : null,
        ),
      ],
    ),

    // Extract Tables and Chat take no options. An empty box rather than an
    // invented setting — a control that does nothing is worse than none.
    AiTask.tables || AiTask.chat => const SizedBox.shrink(),
  };
}

class _Result extends StatelessWidget {
  const _Result({required this.output, required this.onShare});

  final AiTaskOutput output;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (output.note != null) ...<Widget>[
          ToolNotice(icon: Icons.info_outline_rounded, message: output.note!),
          AppSpacing.vLg,
        ],

        if (output.hasText)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              color: context.colors.surfaceContainerLow,
              border: Border.all(color: context.colors.outlineVariant),
            ),
            child: SelectableText(output.text, style: context.texts.bodyMedium),
          ),

        if (output.hasFiles) ...<Widget>[
          AppSpacing.vLg,
          for (final File file in output.files)
            ListTile(
              leading: const Icon(Icons.table_chart_rounded),
              title: Text(
                p.basename(file.path),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: const Text('Saved to your output folder'),
            ),
        ],

        AppSpacing.vXl,
        OutlinedButton.icon(
          onPressed: onShare,
          icon: Icon(
            output.hasFiles ? Icons.ios_share_rounded : Icons.copy_rounded,
          ),
          label: Text(output.hasFiles ? 'Share' : 'Copy'),
        ),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.task,
    required this.state,
    required this.onRun,
  });

  final AiTask task;
  final AiTaskState state;
  final VoidCallback onRun;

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
                if (state.isBusy) ...<Widget>[
                  LinearProgressIndicator(
                    value:
                        state.session.isPreparing &&
                            state.session.prepareFraction > 0
                        ? state.session.prepareFraction
                        : null,
                    borderRadius: AppRadii.rPill,
                  ),
                  AppSpacing.vSm,
                  Text(
                    state.session.prepareLabel ?? 'Working',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ] else
                  FilledButton.icon(
                    onPressed: onRun,
                    icon: Icon(
                      state.hasFinished
                          ? Icons.refresh_rounded
                          : Icons.auto_awesome_rounded,
                    ),
                    label: Text(
                      state.hasFinished ? 'Run again' : 'Run ${task.label}',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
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
