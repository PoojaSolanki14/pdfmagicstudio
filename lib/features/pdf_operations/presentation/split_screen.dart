import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/page_selection.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/page_range_field.dart';
import 'widgets/single_source_tool.dart';
import 'widgets/tool_scaffold.dart';

/// How the user wants the document divided.
enum _SplitStyle {
  everyN('Fixed size', 'Equal chunks of N pages'),
  atPages('At page breaks', 'Cut before the pages you name'),
  ranges('Custom ranges', 'One file per range you type'),
  single('Every page', 'One file per page');

  const _SplitStyle(this.label, this.hint);

  final String label;
  final String hint;
}

/// Divides one PDF into several.
///
/// The four styles exist because "split" means four different things depending
/// on why you are doing it: chapters of fixed length, cuts at known boundaries,
/// a couple of specific extracts, or bursting a scan batch into single pages.
/// Collapsing them into one text field would make the common cases as fiddly as
/// the rare one.
///
/// Whatever the style, the resulting ranges are previewed before anything runs.
/// Splitting produces many files at once and there is no undo, so the user sees
/// exactly what they are about to get.
class SplitScreen extends ConsumerStatefulWidget {
  const SplitScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends ConsumerState<SplitScreen>
    with SingleSourceToolState<SplitScreen> {
  _SplitStyle _style = _SplitStyle.everyN;
  int _chunkSize = 1;
  PageSelection? _breakPoints;
  PageSelection? _customRange;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _chunkSize = 1;
    _breakPoints = null;
    _customRange = null;
  });

  SplitMode? get _mode => switch (_style) {
    _SplitStyle.everyN => _chunkSize >= 1 ? SplitEveryNPages(_chunkSize) : null,
    _SplitStyle.atPages =>
      _breakPoints == null ? null : SplitBeforePages(_breakPoints!),
    _SplitStyle.ranges =>
      _customRange == null
          ? null
          : SplitByRanges(<PageSelection>[_customRange!]),
    _SplitStyle.single => const SplitIntoSinglePages(),
  };

  /// The files that will be produced, so the preview and the guard agree.
  List<PageSelection> get _parts =>
      _mode?.resolve(pageCount) ?? const <PageSelection>[];

  bool get _canSplit =>
      hasSource &&
      _parts.length > 1 &&
      !(_parts.length == 1 && _parts.first.length == pageCount);

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: _parts.length > 1
          ? 'Split into ${_parts.length} files'
          : 'Split',
      actionIcon: Icons.call_split_rounded,
      onAction: _canSplit ? _split : null,
      summary: _summary,
      onResultDismissed: () => setState(() {}),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXl,
                _StylePicker(
                  style: _style,
                  onChanged: (_SplitStyle next) =>
                      setState(() => _style = next),
                ),
                AppSpacing.vXl,
                _buildControls(doc),
                AppSpacing.vXxl,
                _PartsPreview(parts: _parts, style: _style),
              ],
            ),
    );
  }

  Widget _buildControls(SourceDocument doc) {
    switch (_style) {
      case _SplitStyle.everyN:
        return _ChunkSizeControl(
          value: _chunkSize,
          maximum: doc.pageCount,
          onChanged: (int next) => setState(() => _chunkSize = next),
        );

      case _SplitStyle.atPages:
        return PageRangeField(
          key: ValueKey<String>('breaks#${doc.path}'),
          pageCount: doc.pageCount,
          label: 'Start a new file at page',
          onChanged: (PageSelection? next) =>
              setState(() => _breakPoints = next),
        );

      case _SplitStyle.ranges:
        return PageRangeField(
          key: ValueKey<String>('ranges#${doc.path}'),
          pageCount: doc.pageCount,
          label: 'Pages to pull out',
          onChanged: (PageSelection? next) =>
              setState(() => _customRange = next),
        );

      case _SplitStyle.single:
        return _StaticHint(
          icon: Icons.auto_awesome_motion_rounded,
          text:
              'Each of the ${doc.pageCount} pages becomes its own PDF. '
              'That is ${doc.pageCount} files.',
        );
    }
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to divide';
    final List<PageSelection> parts = _parts;
    if (parts.isEmpty) return _style.hint;
    if (parts.length == 1) {
      return 'That produces a single file identical to the original';
    }
    return '${parts.length} files from $pageCount pages';
  }

  Future<void> _split() async {
    final SourceDocument doc = source!;
    final SplitMode mode = _mode!;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .split(doc, mode, onProgress: onProgress),
        );
  }
}

class _StylePicker extends StatelessWidget {
  const _StylePicker({required this.style, required this.onChanged});

  final _SplitStyle style;
  final ValueChanged<_SplitStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: _SplitStyle.values
          .map(
            (_SplitStyle value) => ChoiceChip(
              label: Text(value.label),
              selected: value == style,
              onSelected: (bool _) => onChanged(value),
            ),
          )
          .toList(growable: false),
    );
  }
}

/// Pages-per-file, as a slider with a readout.
///
/// A slider rather than a number field: the useful values are small and
/// adjacent, and dragging one notch is faster than selecting a digit and
/// retyping it.
class _ChunkSizeControl extends StatelessWidget {
  const _ChunkSizeControl({
    required this.value,
    required this.maximum,
    required this.onChanged,
  });

  final int value;
  final int maximum;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    // A chunk as large as the document produces one file, which is not a split.
    final int cap = (maximum - 1).clamp(1, 100);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Pages per file',
          style: context.texts.labelLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: Slider(
                value: value.clamp(1, cap).toDouble(),
                min: 1,
                max: cap.toDouble(),
                divisions: cap > 1 ? cap - 1 : null,
                label: '$value',
                onChanged: (double next) => onChanged(next.round()),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '$value',
                textAlign: TextAlign.end,
                style: context.texts.titleMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The exact files the current settings will produce.
class _PartsPreview extends StatelessWidget {
  const _PartsPreview({required this.parts, required this.style});

  final List<PageSelection> parts;
  final _SplitStyle style;

  /// Long lists are truncated rather than scrolled inside a scroll view, which
  /// would nest two scrollables and make neither work properly.
  static const int _maxShown = 12;

  @override
  Widget build(BuildContext context) {
    if (parts.length < 2) {
      return _StaticHint(icon: Icons.info_outline_rounded, text: style.hint);
    }

    final List<PageSelection> shown = parts.take(_maxShown).toList();
    final int hidden = parts.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('You will get', style: context.texts.titleSmall),
        AppSpacing.vMd,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (int i = 0; i < shown.length; i++)
              _PartChip(index: i + 1, part: shown[i]),
            if (hidden > 0)
              Chip(
                label: Text('+$hidden more'),
                backgroundColor: context.colors.surfaceContainerHigh,
              ),
          ],
        ),
      ],
    );
  }
}

class _PartChip extends StatelessWidget {
  const _PartChip({required this.index, required this.part});

  final int index;
  final PageSelection part;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rSm,
        color: context.colors.primary.withValues(alpha: 0.08),
        border: Border.all(
          color: context.colors.primary.withValues(alpha: 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.picture_as_pdf_rounded,
            size: 14,
            color: context.colors.primary,
          ),
          AppSpacing.hSm,
          Text(
            '$part',
            style: context.texts.labelMedium?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StaticHint extends StatelessWidget {
  const _StaticHint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              text,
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
