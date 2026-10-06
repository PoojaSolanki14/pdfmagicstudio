import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/source_picker.dart';
import 'widgets/tool_scaffold.dart';

/// Combines several PDFs into one.
///
/// The whole screen is a reorderable list, because order is the only decision
/// merging asks the user to make and burying it behind a "sort" menu would be
/// perverse. Documents arrive in the order they were tapped in the picker and
/// can be dragged from there.
class MergeScreen extends ConsumerStatefulWidget {
  const MergeScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends ConsumerState<MergeScreen> {
  final List<SourceDocument> _sources = <SourceDocument>[];

  int get _totalPages =>
      _sources.fold(0, (int sum, SourceDocument s) => sum + s.pageCount);

  int get _totalBytes =>
      _sources.fold(0, (int sum, SourceDocument s) => sum + s.sizeBytes);

  bool get _canMerge => _sources.length >= 2;

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Merge into one PDF',
      actionIcon: Icons.merge_rounded,
      onAction: _canMerge ? _merge : null,
      summary: _summary,
      secondaryAction: _sources.isEmpty
          ? null
          : SecondaryButton(
              label: 'Add more documents',
              icon: Icons.add_rounded,
              onPressed: _addDocuments,
            ),
      onResultDismissed: () => setState(_sources.clear),
      appBarActions: <Widget>[
        if (_sources.isNotEmpty)
          IconButton(
            tooltip: 'Reverse order',
            icon: const Icon(Icons.swap_vert_rounded),
            onPressed: () => setState(() {
              final List<SourceDocument> reversed = _sources.reversed.toList();
              _sources
                ..clear()
                ..addAll(reversed);
            }),
          ),
      ],
      body: _sources.isEmpty
          ? ToolSourcePrompt(tool: widget.tool, onChoose: _addDocuments)
          : _buildList(),
    );
  }

  String get _summary {
    if (_sources.isEmpty) return 'Choose two or more documents to combine';
    if (_sources.length == 1) return 'Add at least one more document';
    return '${_sources.length} documents · $_totalPages pages · '
        '${_totalBytes.asFileSize}';
  }

  Widget _buildList() {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      itemCount: _sources.length,
      onReorderItem: _reorder,
      itemBuilder: (BuildContext context, int index) {
        final SourceDocument source = _sources[index];
        return _MergeTile(
          key: ValueKey<String>('${source.path}#$index'),
          source: source,
          position: index + 1,
          onRemove: () => setState(() => _sources.removeAt(index)),
        );
      },
    );
  }

  /// `onReorderItem` already accounts for the removal, so the new index is the
  /// position the document should end up at — no off-by-one adjustment.
  void _reorder(int oldIndex, int newIndex) {
    setState(() => _sources.insert(newIndex, _sources.removeAt(oldIndex)));
    ref.read(hapticServiceProvider).selection();
  }

  Future<void> _addDocuments() async {
    final List<SourceDocument> picked = await SourcePickerSheet.pick(
      context,
      ref,
      allowMultiple: true,
      excludePaths: _sources.map((SourceDocument s) => s.path).toSet(),
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _sources.addAll(picked));
  }

  Future<void> _merge() async {
    final List<SourceDocument> sources = List<SourceDocument>.of(_sources);
    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .merge(sources, onProgress: onProgress),
        );
  }
}

class _MergeTile extends StatelessWidget {
  const _MergeTile({
    required this.source,
    required this.position,
    required this.onRemove,
    super.key,
  });

  final SourceDocument source;
  final int position;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          color: context.colors.surfaceContainerLow,
          border: Border.all(color: context.colors.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 14,
              backgroundColor: context.colors.primary.withValues(alpha: 0.14),
              child: Text(
                '$position',
                style: context.texts.labelMedium?.copyWith(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AppSpacing.hMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    source.displayName,
                    style: context.texts.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.vXxs,
                  Text(
                    '${source.pageCount} '
                    '${source.pageCount == 1 ? 'page' : 'pages'} · '
                    '${source.sizeBytes.asFileSize}',
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close_rounded),
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
            ),
            ReorderableDragStartListener(
              index: position - 1,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: Icon(
                  Icons.drag_handle_rounded,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
