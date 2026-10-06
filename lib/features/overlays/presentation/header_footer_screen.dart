import 'package:flutter/material.dart';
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
import 'widgets/page_pager.dart';
import 'widgets/page_preview.dart';
import 'widgets/running_text_overlay.dart';

/// Adds running text to the top and bottom margins.
///
/// Six slots — left, centre and right, above and below — because that is the
/// shape a header actually has: a document title on the left and a page number
/// on the right is the commonest layout there is, and one text box with an
/// alignment could not express it.
///
/// Tokens are the reason this is more than six text fields. `{n}`, `{total}`,
/// `{date}`, `{title}` and `{name}` are substituted per page, so "Page {n} of
/// {total}" is one entry rather than a value the user would have to be told
/// they cannot type. The chips insert them, so nobody has to remember the
/// braces.
class HeaderFooterScreen extends ConsumerStatefulWidget {
  const HeaderFooterScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<HeaderFooterScreen> createState() => _HeaderFooterScreenState();
}

class _HeaderFooterScreenState extends ConsumerState<HeaderFooterScreen>
    with SingleSourceToolState<HeaderFooterScreen> {
  final Map<_Slot, TextEditingController> _fields =
      <_Slot, TextEditingController>{
        for (final _Slot slot in _Slot.values) slot: TextEditingController(),
      };

  /// Which field an inserted token goes into. Without this the chips would
  /// need a field to be focused, and tapping a chip takes the focus away.
  _Slot _active = _Slot.headerLeft;

  RunningTextSpec _spec = const RunningTextSpec();
  int _previewIndex = 0;

  @override
  void dispose() {
    for (final TextEditingController controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    for (final TextEditingController controller in _fields.values) {
      controller.clear();
    }
    _spec = const RunningTextSpec();
    _previewIndex = 0;
  });

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Apply and save',
      actionIcon: Icons.vertical_align_top_rounded,
      onAction: hasSource && _spec.isUsable ? _apply : null,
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
                _TokenBar(onInsert: _insertToken),

                AppSpacing.vXl,
                _buildBand('Header', <_Slot>[
                  _Slot.headerLeft,
                  _Slot.headerCentre,
                  _Slot.headerRight,
                ]),
                AppSpacing.vXl,
                _buildBand('Footer', <_Slot>[
                  _Slot.footerLeft,
                  _Slot.footerCentre,
                  _Slot.footerRight,
                ]),

                // Only worth asking once a slot actually carries a number.
                // Offering roman numerals to someone typing a company name
                // would be a control with nothing to act on.
                if (_spec.usesNumbering) ...<Widget>[
                  AppSpacing.vLg,
                  _NumberingRow(
                    numbering: _spec.numbering,
                    pageCount: doc.pageCount,
                    onChanged: (PageNumbering next) =>
                        setState(() => _spec = _spec.copyWith(numbering: next)),
                  ),
                ],

                AppSpacing.vXxl,
                Row(
                  children: <Widget>[
                    FilterChip(
                      label: const Text('Bold'),
                      selected: _spec.isBold,
                      onSelected: (bool next) =>
                          setState(() => _spec = _spec.copyWith(isBold: next)),
                    ),
                    AppSpacing.hSm,
                    FilterChip(
                      label: const Text('Italic'),
                      selected: _spec.isItalic,
                      onSelected: (bool next) => setState(
                        () => _spec = _spec.copyWith(isItalic: next),
                      ),
                    ),
                  ],
                ),
                AppSpacing.vLg,
                _SizeSlider(
                  value: _spec.fontFraction,
                  onChanged: (double next) => setState(
                    () => _spec = _spec.copyWith(fontFraction: next),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildBand(String title, List<_Slot> slots) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, style: context.texts.titleSmall),
        AppSpacing.vSm,
        for (final _Slot slot in slots) ...<Widget>[
          TextField(
            controller: _fields[slot],
            onTap: () => setState(() => _active = slot),
            onChanged: (_) => _rebuildSpec(),
            decoration: InputDecoration(
              labelText: slot.label,
              isDense: true,
              prefixIcon: Icon(slot.icon, size: 20),
            ),
          ),
          AppSpacing.vSm,
        ],
      ],
    );
  }

  void _insertToken(String token) {
    final TextEditingController controller = _fields[_active]!;
    final TextSelection selection = controller.selection;

    // Inserting at the caret when there is one, appending when the field has
    // never been focused — `TextSelection` reports -1 in that case, and using
    // it as an index would throw.
    final int at = selection.isValid ? selection.end : controller.text.length;
    final String text = controller.text;
    controller
      ..text = text.substring(0, at) + token + text.substring(at)
      ..selection = TextSelection.collapsed(offset: at + token.length);

    _rebuildSpec();
  }

  void _rebuildSpec() => setState(() {
    _spec = _spec.copyWith(
      header: TextBand(
        left: _fields[_Slot.headerLeft]!.text,
        centre: _fields[_Slot.headerCentre]!.text,
        right: _fields[_Slot.headerRight]!.text,
      ),
      footer: TextBand(
        left: _fields[_Slot.footerLeft]!.text,
        centre: _fields[_Slot.footerCentre]!.text,
        right: _fields[_Slot.footerRight]!.text,
      ),
    );
  });

  String get _summary {
    if (!hasSource) return 'Choose a PDF';
    if (!_spec.isUsable) return 'Type something for the header or the footer';

    final int slots = _spec.header.slots.length + _spec.footer.slots.length;
    return '$slots ${slots == 1 ? 'entry' : 'entries'} on all $pageCount pages';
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
                outputName: '${doc.displayName} — headed',
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

enum _Slot {
  headerLeft('Top left', Icons.format_align_left_rounded),
  headerCentre('Top centre', Icons.format_align_center_rounded),
  headerRight('Top right', Icons.format_align_right_rounded),
  footerLeft('Bottom left', Icons.format_align_left_rounded),
  footerCentre('Bottom centre', Icons.format_align_center_rounded),
  footerRight('Bottom right', Icons.format_align_right_rounded);

  const _Slot(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// How `{n}` counts, shown only once something is counting.
///
/// The same [PageNumbering] the dedicated numbering tool builds — a header
/// carrying a page number needs the same two answers that tool asks for, and
/// giving them a second model would let the two disagree about what "start at
/// 47" means.
class _NumberingRow extends StatelessWidget {
  const _NumberingRow({
    required this.numbering,
    required this.pageCount,
    required this.onChanged,
  });

  final PageNumbering numbering;
  final int pageCount;
  final ValueChanged<PageNumbering> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Numbering', style: context.texts.titleSmall),
        AppSpacing.vSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final PageNumberStyle style in PageNumberStyle.values)
              ChoiceChip(
                label: Text(style.label),
                selected: numbering.style == style,
                onSelected: (_) => onChanged(numbering.copyWith(style: style)),
              ),
          ],
        ),
        AppSpacing.vMd,
        Row(
          children: <Widget>[
            Expanded(
              child: _Stepper(
                label: 'First number',
                value: numbering.startAt,
                min: 1,
                max: 9999,
                onChanged: (int next) =>
                    onChanged(numbering.copyWith(startAt: next)),
              ),
            ),
            AppSpacing.hLg,
            Expanded(
              child: _Stepper(
                label: 'Start on page',
                value: numbering.firstNumberedPage,
                min: 1,
                max: pageCount,
                onChanged: (int next) =>
                    onChanged(numbering.copyWith(firstNumberedPage: next)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Plus and minus rather than a keyboard: both of these move by one in
/// practice, and a numeric field here would open the keyboard over the preview
/// the user is checking against.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        Row(
          children: <Widget>[
            IconButton(
              tooltip: 'Down',
              icon: const Icon(Icons.remove_rounded),
              onPressed: value > min ? () => onChanged(value - 1) : null,
            ),
            Expanded(
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: context.texts.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Up',
              icon: const Icon(Icons.add_rounded),
              onPressed: value < max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// The tokens, with what each becomes, so nobody has to guess.
class _TokenBar extends StatelessWidget {
  const _TokenBar({required this.onInsert});

  final ValueChanged<String> onInsert;

  static const Map<String, String> _explains = <String, String>{
    OverlayToken.page: 'page number',
    OverlayToken.total: 'page count',
    OverlayToken.date: "today's date",
    OverlayToken.title: 'document title',
    OverlayToken.fileName: 'file name',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Insert', style: context.texts.titleSmall),
        AppSpacing.vXs,
        Text(
          'Tapping one adds it to the field you last touched.',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        AppSpacing.vSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final MapEntry<String, String> token in _explains.entries)
              ActionChip(
                label: Text(token.value),
                avatar: const Icon(Icons.add_rounded, size: 16),
                onPressed: () => onInsert(token.key),
              ),
          ],
        ),
      ],
    );
  }
}

class _SizeSlider extends StatelessWidget {
  const _SizeSlider({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    // Shown in points against A4's 842pt height rather than as a fraction:
    // "10pt" means something to everyone and "0.014" means something to nobody.
    final int points = (value * 842).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text('Text size', style: context.texts.titleSmall),
            Text(
              'about ${points}pt',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(0.008, 0.03),
          min: 0.008,
          max: 0.03,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
