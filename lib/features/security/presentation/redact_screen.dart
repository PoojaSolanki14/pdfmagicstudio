import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/domain/redaction.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/redaction_canvas.dart';

/// Permanently removes marked areas of a document.
///
/// The interaction is one gesture — drag a box over what should go — because
/// that is the whole task, and anything more elaborate would put a tool palette
/// between the user and an operation that has to be understood exactly.
///
/// What the screen has to earn is trust in the *result*, so it states, before
/// anything is marked, the two things that separate this from drawing a black
/// rectangle: the content is genuinely gone, and the pages it was on become
/// images. Both are consequences of the only implementation that is honest —
/// see `redaction_engine.dart`.
class RedactScreen extends ConsumerStatefulWidget {
  const RedactScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<RedactScreen> createState() => _RedactScreenState();
}

class _RedactScreenState extends ConsumerState<RedactScreen>
    with SingleSourceToolState<RedactScreen> {
  static const Uuid _uuid = Uuid();

  RedactionPlan _plan = RedactionPlan.empty;
  int _pageIndex = 0;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _plan = RedactionPlan.empty;
    _pageIndex = 0;
  });

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Remove and save',
      actionIcon: Icons.visibility_off_rounded,
      onAction: hasSource && _plan.isNotEmpty ? _confirmAndRedact : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      appBarActions: <Widget>[
        if (_plan.isNotEmpty)
          IconButton(
            tooltip: 'Clear every area',
            icon: const Icon(Icons.layers_clear_rounded),
            onPressed: () => setState(() => _plan = RedactionPlan.empty),
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vLg,

                const _RedactionNotice(),
                AppSpacing.vLg,

                RedactionCanvas(
                  key: ValueKey<String>('${doc.path}#$_pageIndex'),
                  file: doc.file,
                  pageIndex: _pageIndex,
                  areas: _plan.onPage(_pageIndex),
                  onAdded: _add,
                  onRemoved: (String id) =>
                      setState(() => _plan = _plan.removing(id)),
                ),

                AppSpacing.vMd,
                _PageStepper(
                  index: _pageIndex,
                  pageCount: doc.pageCount,
                  markedPages: _plan.pageIndices,
                  onChanged: (int next) => setState(() => _pageIndex = next),
                ),

                if (_plan.onPage(_pageIndex).isNotEmpty) ...<Widget>[
                  AppSpacing.vSm,
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Clear this page'),
                      onPressed: () => setState(
                        () => _plan = _plan.clearingPage(_pageIndex),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  void _add(Rect bounds) {
    ref.read(hapticServiceProvider).selection();
    setState(
      () => _plan = _plan.adding(
        RedactionArea(id: _uuid.v4(), pageIndex: _pageIndex, bounds: bounds),
      ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to redact';
    if (_plan.isEmpty) return 'Drag across anything that should be removed';

    final int pages = _plan.pageIndices.length;
    return '${_plan.describe()} · $pages '
        '${pages == 1 ? 'page becomes' : 'pages become'} an image';
  }

  /// The one destructive operation in the app that asks twice.
  ///
  /// Every other tool writes a new file and leaves the original alone, which
  /// this one does too — but the *point* of this one is that something becomes
  /// unrecoverable, and a user who marked the wrong paragraph should meet a
  /// question rather than a finished file.
  Future<void> _confirmAndRedact() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Remove this content?',
      message:
          'The marked areas will be erased from the copy — not covered over. '
          'The ${_plan.pageIndices.length} affected '
          '${_plan.pageIndices.length == 1 ? 'page' : 'pages'} will become '
          'images, so their text will no longer be selectable or searchable.',
      confirmLabel: 'Remove',
      icon: Icons.visibility_off_rounded,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final SourceDocument doc = source!;
    final RedactionPlan plan = _plan;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .redact(doc, plan, onProgress: onProgress),
        );
  }
}

/// Steps through pages, marking which ones already carry areas.
class _PageStepper extends StatelessWidget {
  const _PageStepper({
    required this.index,
    required this.pageCount,
    required this.markedPages,
    required this.onChanged,
  });

  final int index;
  final int pageCount;
  final List<int> markedPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool isMarked = markedPages.contains(index);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        IconButton(
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: index > 0 ? () => onChanged(index - 1) : null,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Page ${index + 1} of $pageCount',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            if (markedPages.isNotEmpty)
              Text(
                isMarked
                    ? 'Marked'
                    : 'Marked: ${markedPages.map((int i) => i + 1).join(', ')}',
                style: context.texts.labelSmall?.copyWith(
                  color: context.colors.error,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        IconButton(
          tooltip: 'Next page',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: index < pageCount - 1 ? () => onChanged(index + 1) : null,
        ),
      ],
    );
  }
}

class _RedactionNotice extends StatelessWidget {
  const _RedactionNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.shield_moon_rounded,
            size: 20,
            color: context.colors.onSurfaceVariant,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'Marked areas are erased, not covered: the pages they sit on are '
              'rebuilt from pixels, so nothing can be selected out from '
              'underneath. Those pages become images — their text stops being '
              'searchable, and the file gets larger. Pages you do not mark are '
              'untouched.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
