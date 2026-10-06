import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../domain/page_plan.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/page_tile.dart';
import 'widgets/reorderable_page_grid.dart';
import 'widgets/single_source_tool.dart';
import 'widgets/tool_scaffold.dart';

/// Reorder, rotate, duplicate and delete pages on one canvas.
///
/// This is the tool the other page tools are special cases of, and the only one
/// that needs a mutable plan rather than a selection — `PagePlan` is the state,
/// and every gesture is a pure transformation of it. Undo is therefore just a
/// stack of previous plans, which is why it is offered here and nowhere else.
///
/// Reordering forces the engine's rebuild path, which does not carry
/// annotations across. The tool says so once, when the user first moves a page,
/// rather than burying it in a help screen or not mentioning it at all.
class OrganisePagesScreen extends ConsumerStatefulWidget {
  const OrganisePagesScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<OrganisePagesScreen> createState() =>
      _OrganisePagesScreenState();
}

class _OrganisePagesScreenState extends ConsumerState<OrganisePagesScreen>
    with SingleSourceToolState<OrganisePagesScreen> {
  PagePlan _plan = PagePlan.empty;
  final List<PagePlan> _history = <PagePlan>[];
  bool _warnedAboutRebuild = false;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _plan = source == null
        ? PagePlan.empty
        : PagePlan.identity(source.pageCount);
    _history.clear();
    _warnedAboutRebuild = false;
  });

  bool get _hasChanges => hasSource && !_plan.isNoOpFor(pageCount);

  /// Applies [next] and records the previous plan for undo.
  void _apply(PagePlan next) {
    setState(() {
      _history.add(_plan);
      if (_history.length > 30) _history.removeAt(0);
      _plan = next;
    });
    ref.read(hapticServiceProvider).selection();
  }

  void _undo() {
    if (_history.isEmpty) return;
    setState(() => _plan = _history.removeLast());
  }

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Save arrangement',
      actionIcon: Icons.check_rounded,
      onAction: _hasChanges ? _save : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      appBarActions: <Widget>[
        if (hasSource) ...<Widget>[
          IconButton(
            tooltip: 'Undo',
            icon: const Icon(Icons.undo_rounded),
            onPressed: _history.isEmpty ? null : _undo,
          ),
          IconButton(
            tooltip: 'Reverse page order',
            icon: const Icon(Icons.swap_vert_rounded),
            onPressed: _plan.length < 2 ? null : () => _apply(_plan.reversed()),
          ),
          IconButton(
            tooltip: 'Start over',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: _hasChanges
                ? () => _apply(PagePlan.identity(pageCount))
                : null,
          ),
        ],
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ToolSourceHeader(source: doc, onChange: chooseSource),
                ),
                Expanded(child: _buildGrid(doc)),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to rearrange';
    if (_plan.isEmpty) return 'A document has to keep at least one page';
    if (!_hasChanges) return 'Drag pages to reorder · tap a page for actions';

    final List<String> changes = <String>[
      '${_plan.length} ${_plan.length == 1 ? 'page' : 'pages'}',
      if (_plan.length != pageCount) 'was $pageCount',
      if (_plan.hasRotations) 'rotations applied',
    ];
    return changes.join(' · ');
  }

  Widget _buildGrid(SourceDocument doc) {
    if (_plan.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'Every page has been removed. Undo, or start over.',
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ReorderablePageGrid(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: _plan.length,
      onReorder: _onReorder,
      maxTileWidth: context.responsive<double>(compact: 120, medium: 140),
      itemBuilder: (BuildContext context, int position) {
        final PlannedPage page = _plan.pages[position];
        return PageTile(
          // Position and source together: two copies of the same source page
          // are distinct tiles, and a tile that moves keeps its identity.
          key: ValueKey<String>('${page.sourceIndex}@$position'),
          file: doc.file,
          sourceIndex: page.sourceIndex,
          displayNumber: position + 1,
          turn: page.turn,
          onTap: () => _showPageActions(position),
        );
      },
    );
  }

  void _onReorder(int from, int to) {
    _apply(_plan.moving(from, to));
    _warnAboutRebuildOnce();
  }

  /// Reordering and duplicating force the engine to rebuild the document, which
  /// costs annotations. Said once per session, on the first gesture that causes
  /// it — a dialog on every drag would be intolerable, and never saying it
  /// would mean a user losing highlights without knowing why.
  void _warnAboutRebuildOnce() {
    if (_warnedAboutRebuild || !mounted) return;
    _warnedAboutRebuild = true;
    AppFeedback.info(
      context,
      'Reordering rebuilds the document — any comments or form fields will '
      'not carry over.',
    );
  }

  Future<void> _showPageActions(int position) async {
    final PlannedPage page = _plan.pages[position];

    await AppFeedback.sheet<void>(
      context,
      title: 'Page ${position + 1}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.rotate_90_degrees_cw_rounded),
            title: const Text('Rotate right'),
            subtitle: Text(page.turn.label),
            onTap: () {
              Navigator.of(context).pop();
              _apply(_plan.rotatingAt(position, clockwise: true));
            },
          ),
          ListTile(
            leading: const Icon(Icons.rotate_90_degrees_ccw_rounded),
            title: const Text('Rotate left'),
            onTap: () {
              Navigator.of(context).pop();
              _apply(_plan.rotatingAt(position, clockwise: false));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_rounded),
            title: const Text('Duplicate'),
            onTap: () {
              Navigator.of(context).pop();
              _apply(_plan.duplicatingAt(position));
              _warnAboutRebuildOnce();
            },
          ),
          ListTile(
            leading: Icon(
              Icons.delete_outline_rounded,
              color: context.colors.error,
            ),
            title: Text(
              'Remove',
              style: TextStyle(color: context.colors.error),
            ),
            onTap: () {
              Navigator.of(context).pop();
              _apply(_plan.removingAt(position));
            },
          ),
          AppSpacing.vLg,
        ],
      ),
    );
  }

  Future<void> _save() async {
    final SourceDocument doc = source!;
    final PagePlan plan = _plan;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .applyPlan(
                doc,
                plan,
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}
