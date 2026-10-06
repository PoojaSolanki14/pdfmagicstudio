import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/conversion.dart';
import '../providers/convert_providers.dart';
import 'widgets/choice_cards.dart';

/// Pulls the text out of a document.
///
/// The one thing this screen has to get across, and the reason most
/// implementations of it feel broken: **it reads the text a PDF contains, and a
/// scan contains none.** A photographed page is a picture of words, so this tool
/// returns almost nothing from it however legible it is to a human. Users
/// reasonably read that as a bug.
///
/// So the limitation is stated up front, before anything runs, and again on the
/// result when the document turns out to have been a scan — with OCR named as the
/// thing that fixes it rather than left as an exercise.
class PdfToTextScreen extends ConsumerStatefulWidget {
  const PdfToTextScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<PdfToTextScreen> createState() => _PdfToTextScreenState();
}

class _PdfToTextScreenState extends ConsumerState<PdfToTextScreen>
    with SingleSourceToolState<PdfToTextScreen> {
  TextExtractionSettings _settings = const TextExtractionSettings();

  @override
  void onSourceChanged(SourceDocument? source) =>
      setState(() => _settings = const TextExtractionSettings());

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Extract text',
      actionIcon: Icons.text_snippet_rounded,
      onAction: hasSource ? _extract : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),

                AppSpacing.vXl,
                Text('How to arrange it', style: context.texts.titleSmall),
                AppSpacing.vSm,
                ChoiceCardList<TextLayoutMode>(
                  selected: _settings.mode,
                  onSelected: (TextLayoutMode mode) => setState(
                    () => _settings = _settings.copyWith(mode: mode),
                  ),
                  options: <ChoiceOption<TextLayoutMode>>[
                    for (final TextLayoutMode mode in TextLayoutMode.values)
                      ChoiceOption<TextLayoutMode>(
                        value: mode,
                        label: mode.label,
                        detail: mode.detail,
                      ),
                  ],
                ),

                AppSpacing.vMd,
                SwitchListTile(
                  value: _settings.markPageBreaks,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark where each page starts'),
                  subtitle: Text(
                    'Writes a "--- Page 4 ---" line between pages. Worth '
                    'keeping: the usual reason to do this is to find something, '
                    'and a hit with no page number sends you back to the '
                    'document to hunt for it.',
                    style: context.texts.bodySmall,
                  ),
                  onChanged: (bool next) => setState(
                    () => _settings = _settings.copyWith(markPageBreaks: next),
                  ),
                ),

                AppSpacing.vXl,
                const ToolNotice(
                  icon: Icons.document_scanner_rounded,
                  message:
                      'This reads the text the document is made of. If its '
                      'pages are scans or photographs, there is no text in '
                      'them to read — only a picture of some — and this will '
                      'come back nearly empty. Run OCR on the document first '
                      'and the words become real text.',
                ),
              ],
            ),
    );
  }

  String get _summary {
    final SourceDocument? doc = source;
    if (doc == null) return 'Choose a PDF to read';
    return 'Reading ${doc.pageCount} '
        '${doc.pageCount == 1 ? 'page' : 'pages'} · ${_settings.mode.label}';
  }

  Future<void> _extract() async {
    final SourceDocument doc = source!;
    final TextExtractionSettings settings = _settings;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          // A `.txt` is not a document the PDF library should list. It goes to
          // the output folder, and the result sheet opens and shares it.
          saveToLibrary: false,
          operation: (JobProgressCallback onProgress) => ref
              .read(conversionRepositoryProvider)
              .pdfToText(doc, settings, onProgress: onProgress),
        );
  }
}
