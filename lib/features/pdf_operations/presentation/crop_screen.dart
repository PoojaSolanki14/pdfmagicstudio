import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/page_selection.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/crop_canvas.dart';
import 'widgets/page_range_field.dart';
import 'widgets/page_tile.dart';
import 'widgets/single_source_tool.dart';
import 'widgets/tool_scaffold.dart';

/// Trims margins off the pages.
///
/// The rectangle is dragged over a real rendered page rather than a diagram,
/// because the only question crop asks is "does this cut off anything I need",
/// and no abstraction answers it. The preview page can be changed so a user can
/// check the crop against the widest page in the document before committing.
///
/// Crop is destructive in a way the other page tools are not: the trimmed
/// content is clipped away rather than hidden, so it cannot be recovered by
/// dragging the box back out afterwards. The output is a new file, so the
/// original always survives.
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends ConsumerState<CropScreen>
    with SingleSourceToolState<CropScreen> {
  CropInsets _insets = CropInsets.none;
  PageSelection _pages = PageSelection.empty;
  int _previewIndex = 0;
  bool _limitPages = false;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _insets = CropInsets.none;
    _pages = PageSelection.empty;
    _previewIndex = 0;
    _limitPages = false;
  });

  /// An empty selection crops the whole document, which is the common case.
  PageSelection get _targets => _limitPages ? _pages : PageSelection.empty;

  bool get _canCrop =>
      hasSource &&
      _insets.isValid &&
      !_insets.isEmpty &&
      (!_limitPages || _pages.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Crop and save',
      actionIcon: Icons.crop_rounded,
      onAction: _canCrop ? _crop : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      appBarActions: <Widget>[
        if (hasSource && !_insets.isEmpty)
          IconButton(
            tooltip: 'Reset the crop',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => setState(() => _insets = CropInsets.none),
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXl,
                _buildCanvas(doc),
                AppSpacing.vMd,
                _PreviewPagePicker(
                  index: _previewIndex,
                  pageCount: doc.pageCount,
                  onChanged: (int next) => setState(() => _previewIndex = next),
                ),
                AppSpacing.vXl,
                _MarginPresets(
                  onPick: (CropInsets preset) =>
                      setState(() => _insets = preset),
                ),
                AppSpacing.vXl,
                _buildScopeControls(doc),
              ],
            ),
    );
  }

  Widget _buildCanvas(SourceDocument doc) {
    return AspectRatio(
      // Portrait A4-ish. The preview letterboxes inside it via BoxFit.contain,
      // so a landscape page still shows whole — the crop fractions are relative
      // to the *canvas*, which is what the handles move within.
      aspectRatio: 0.72,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          color: context.colors.surfaceContainer,
        ),
        child: ClipRRect(
          borderRadius: AppRadii.rMd,
          child: CropCanvas(
            insets: _insets,
            onChanged: (CropInsets next) => setState(() => _insets = next),
            child: PageTile(
              key: ValueKey<String>('${doc.path}#$_previewIndex'),
              file: doc.file,
              sourceIndex: _previewIndex,
              displayNumber: _previewIndex + 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScopeControls(SourceDocument doc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _limitPages,
          title: const Text('Only crop certain pages'),
          subtitle: Text(
            _limitPages
                ? 'Everything else is left untouched'
                : 'All ${doc.pageCount} pages will be cropped',
            style: context.texts.bodySmall,
          ),
          onChanged: (bool next) => setState(() {
            _limitPages = next;
            if (!next) _pages = PageSelection.empty;
          }),
        ),
        if (_limitPages) ...<Widget>[
          AppSpacing.vMd,
          PageRangeField(
            key: ValueKey<String>('crop-pages#${doc.path}'),
            pageCount: doc.pageCount,
            onChanged: (PageSelection? next) =>
                setState(() => _pages = next ?? PageSelection.empty),
          ),
        ],
      ],
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to crop';
    if (_insets.isEmpty) return 'Drag the corners to choose what to keep';
    if (!_insets.isValid) return 'That leaves too little of the page';

    final String kept =
        '${(_insets.widthFraction * 100).round()}% × '
        '${(_insets.heightFraction * 100).round()}% kept';
    final String scope = _limitPages
        ? (_pages.isEmpty
              ? 'no pages chosen'
              : '${_pages.length} of $pageCount pages')
        : 'all $pageCount pages';
    return '$kept · $scope';
  }

  Future<void> _crop() async {
    final SourceDocument doc = source!;
    final CropInsets insets = _insets;
    final PageSelection targets = _targets;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .cropPages(doc, targets, insets, onProgress: onProgress),
        );
  }
}

/// Steps the preview through the document without leaving the crop.
class _PreviewPagePicker extends StatelessWidget {
  const _PreviewPagePicker({
    required this.index,
    required this.pageCount,
    required this.onChanged,
  });

  final int index;
  final int pageCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        IconButton(
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: index > 0 ? () => onChanged(index - 1) : null,
        ),
        Text(
          'Previewing page ${index + 1} of $pageCount',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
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

/// Symmetric margin presets, for the common "trim the scanner border" case
/// where dragging four corners to the same inset by hand is needless work.
class _MarginPresets extends StatelessWidget {
  const _MarginPresets({required this.onPick});

  final ValueChanged<CropInsets> onPick;

  static const List<(String, double)> _presets = <(String, double)>[
    ('Trim 2%', 0.02),
    ('Trim 5%', 0.05),
    ('Trim 10%', 0.10),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final (String label, double amount) in _presets)
          ActionChip(
            label: Text(label),
            onPressed: () => onPick(
              CropInsets(
                left: amount,
                top: amount,
                right: amount,
                bottom: amount,
              ),
            ),
          ),
        ActionChip(
          label: const Text('Reset'),
          onPressed: () => onPick(CropInsets.none),
        ),
      ],
    );
  }
}
