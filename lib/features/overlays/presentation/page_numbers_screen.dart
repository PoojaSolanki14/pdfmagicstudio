import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/page_overlay.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/anchor_picker.dart';
import 'widgets/page_pager.dart';
import 'widgets/page_preview.dart';
import 'widgets/running_text_overlay.dart';

/// Stamps numbering onto the pages.
///
/// Underneath this is the header-and-footer tool with one slot filled — see
/// [RunningTextSpec] — but the two are not one screen, because the questions
/// differ. Numbering asks "which corner, what style, starting from what"; a
/// header asks "what should it say". Merging them would give both tools the
/// union of two control sets and make each harder to use than it needs to be.
///
/// The two settings that exist because real documents need them: numbering can
/// start from a page other than the first (a title page is rarely "1"), and the
/// first number can be something other than 1 (a chapter continuing from
/// another file).
class PageNumbersScreen extends ConsumerStatefulWidget {
  const PageNumbersScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<PageNumbersScreen> createState() => _PageNumbersScreenState();
}

class _PageNumbersScreenState extends ConsumerState<PageNumbersScreen>
    with SingleSourceToolState<PageNumbersScreen> {
  /// The four templates that cover almost every document, plus a free-text
  /// escape hatch for the rest.
  static const List<(String, String)> _formats = <(String, String)>[
    ('{n}', '3'),
    ('Page {n}', 'Page 3'),
    ('{n} of {total}', '3 of 12'),
    ('— {n} —', '— 3 —'),
  ];

  final TextEditingController _startAt = TextEditingController(text: '1');
  final TextEditingController _firstPage = TextEditingController(text: '1');

  String _format = '{n}';
  OverlayAnchor _anchor = OverlayAnchor.bottomCentre;
  PageNumbering _numbering = PageNumbering.standard;
  int _previewIndex = 0;

  @override
  void dispose() {
    _startAt.dispose();
    _firstPage.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _previewIndex = 0;
    _numbering = PageNumbering.standard;
    _startAt.text = '1';
    _firstPage.text = '1';
  });

  RunningTextSpec get _spec {
    final TextBand band = TextBand.at(_anchor, _format);
    return RunningTextSpec(
      header: _anchor.isTop ? band : TextBand.empty,
      footer: _anchor.isTop ? TextBand.empty : band,
      numbering: _numbering,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Add numbers and save',
      actionIcon: Icons.format_list_numbered_rounded,
      onAction: hasSource ? _apply : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vLg,

                PagePreview(
                  file: doc.file,
                  pageIndex: _previewIndex,
                  overlayBuilder: (BuildContext context, Size page) =>
                      RunningTextOverlay(
                        spec: _spec,
                        page: page,
                        pageIndex: _previewIndex,
                        pageCount: doc.pageCount,
                        documentName: doc.displayName,
                      ),
                ),
                AppSpacing.vSm,
                PagePager(
                  index: _previewIndex,
                  pageCount: doc.pageCount,
                  onChanged: (int next) => setState(() => _previewIndex = next),
                ),

                AppSpacing.vXl,
                AnchorPicker(
                  anchor: _anchor,
                  // The middle row is not a margin, and a number in the middle
                  // of the page is a mistake rather than a choice.
                  allowed: OverlayAnchor.values
                      .where((OverlayAnchor a) => a.vertical != 0)
                      .toList(growable: false),
                  onChanged: (OverlayAnchor next) =>
                      setState(() => _anchor = next),
                ),

                AppSpacing.vXxl,
                Text('Format', style: context.texts.titleSmall),
                AppSpacing.vSm,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (final (String template, String example) in _formats)
                      ChoiceChip(
                        label: Text(example),
                        selected: _format == template,
                        onSelected: (_) => setState(() => _format = template),
                      ),
                  ],
                ),

                AppSpacing.vXl,
                Text('Style', style: context.texts.titleSmall),
                AppSpacing.vSm,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (final PageNumberStyle style in PageNumberStyle.values)
                      ChoiceChip(
                        label: Text(style.label),
                        selected: _numbering.style == style,
                        onSelected: (_) => setState(
                          () => _numbering = _numbering.copyWith(style: style),
                        ),
                      ),
                  ],
                ),

                AppSpacing.vXl,
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _NumberField(
                        controller: _startAt,
                        label: 'First number',
                        helper: 'What the first numbered page is called',
                        onChanged: (int value) => setState(
                          () =>
                              _numbering = _numbering.copyWith(startAt: value),
                        ),
                      ),
                    ),
                    AppSpacing.hLg,
                    Expanded(
                      child: _NumberField(
                        controller: _firstPage,
                        label: 'Start on page',
                        helper: 'Pages before this get no number',
                        max: doc.pageCount,
                        onChanged: (int value) => setState(
                          () => _numbering = _numbering.copyWith(
                            firstNumberedPage: value,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to number';

    final int numbered = pageCount - (_numbering.firstNumberedPage - 1);
    final String example = _numbering.style.format(_numbering.startAt);
    return '${_anchor.label.toLowerCase()} · starts at $example · '
        '$numbered of $pageCount pages numbered';
  }

  Future<void> _apply() async {
    final SourceDocument doc = source!;
    final RunningTextSpec spec = _spec;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .addRunningText(
                doc,
                spec,
                outputName: '${doc.displayName} — numbered',
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// A small integer field that never reports a value outside its range, so the
/// spec it feeds cannot hold one.
class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.helper,
    required this.onChanged,
    this.max = 9999,
  });

  final TextEditingController controller;
  final String label;
  final String helper;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
      ),
      onChanged: (String value) {
        final int parsed = int.tryParse(value) ?? 1;
        onChanged(parsed.clamp(1, max));
      },
    );
  }
}
