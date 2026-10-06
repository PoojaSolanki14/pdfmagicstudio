import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/data/file_import_service.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/conversion.dart';
import '../providers/convert_providers.dart';
import 'widgets/choice_cards.dart';
import 'widgets/source_file_header.dart';

/// Typesets a text file as a PDF.
///
/// Accepts three formats and is explicit that only one of them arrives intact.
/// Plain text has no formatting to lose. HTML and RTF do, and it does not
/// survive — the words, their order and their paragraph breaks do. That is stated
/// as soon as such a file is chosen, because someone converting a styled document
/// and expecting their headings to stay headings will read a plain result as a
/// failure rather than as the documented behaviour.
///
/// The monospaced switch exists for a specific and common case: a plain-text file
/// whose alignment carries meaning. A log, a config file, source code or an ASCII
/// table is destroyed by a proportional font, and there is no way for the app to
/// detect which it is holding.
class TextToPdfScreen extends ConsumerStatefulWidget {
  const TextToPdfScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<TextToPdfScreen> createState() => _TextToPdfScreenState();
}

class _TextToPdfScreenState extends ConsumerState<TextToPdfScreen>
    with SourceFileToolState<TextToPdfScreen> {
  TextToPdfSettings _settings = const TextToPdfSettings();
  TextSourceFormat? _format;

  @override
  PickerScope get pickerScope => PickerScope.documents;

  @override
  String? rejectionReasonFor(File file) {
    final String extension = p.extension(file.path);
    if (TextSourceFormat.forExtension(extension) != null) return null;

    // Named rather than generic. "Unsupported file" leaves the user guessing
    // whether they picked the wrong file or the tool is broken; naming the
    // extension and the alternative tool answers both.
    final String label = extension.isEmpty
        ? 'That file has no extension'
        : '${extension.toUpperCase()} files';
    return '$label cannot be typeset here. This tool takes TXT, HTML and RTF. '
        'For a Word, Excel or PowerPoint file, use Office to PDF.';
  }

  @override
  void onSourceFileChanged(File? file) => setState(() {
    _format = file == null
        ? null
        : TextSourceFormat.forExtension(p.extension(file.path));
    _settings = const TextToPdfSettings();
  });

  @override
  Widget build(BuildContext context) {
    final File? file = sourceFile;
    final TextSourceFormat? format = _format;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Make a PDF',
      actionIcon: Icons.picture_as_pdf_rounded,
      onAction: file != null && format != null ? _convert : null,
      summary: _summary,
      onResultDismissed: () {},
      body: file == null || format == null
          ? EmptyStateView(
              icon: widget.tool.icon,
              title: widget.tool.label,
              message:
                  'Turn a TXT, HTML or RTF file into a paginated PDF. Choose a '
                  'file to begin.',
              accent: widget.tool.accent,
              actionLabel: 'Choose a file',
              onAction: chooseSourceFile,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SourceFileHeader(
                  file: file,
                  onChange: chooseSourceFile,
                  subtitle: format.label,
                ),

                if (format.losesFormatting) ...<Widget>[
                  AppSpacing.vXl,
                  ToolNotice(
                    icon: Icons.format_clear_rounded,
                    isWarning: true,
                    message:
                        'The ${format.label} formatting will not survive. '
                        'Headings, bold, colour, tables and images all become '
                        'plain body text. The words, their order and their '
                        'paragraphs are kept exactly. Rendering '
                        '${format.label} faithfully is a browser\'s job, and an '
                        'app that claimed otherwise would mangle it quietly '
                        'instead of saying so.',
                  ),
                ],

                AppSpacing.vXl,
                Text('Typeface', style: context.texts.titleSmall),
                AppSpacing.vSm,
                ChoiceCardList<bool>(
                  selected: _settings.isMonospaced,
                  onSelected: (bool mono) => setState(
                    () => _settings = _settings.copyWith(isMonospaced: mono),
                  ),
                  options: const <ChoiceOption<bool>>[
                    ChoiceOption<bool>(
                      value: false,
                      label: 'Helvetica',
                      badge: 'proportional',
                      detail:
                          'Reads like a document. The right choice for prose.',
                    ),
                    ChoiceOption<bool>(
                      value: true,
                      label: 'Courier',
                      badge: 'fixed width',
                      detail:
                          'Every character the same width, so columns line up. '
                          'Use this for a log, a config file, source code or '
                          'anything whose alignment means something.',
                    ),
                  ],
                ),

                AppSpacing.vXl,
                _PointSlider(
                  label: 'Text size',
                  value: _settings.effectiveFontSize,
                  min: 7,
                  max: 20,
                  divisions: 13,
                  onChanged: (double next) => setState(
                    () => _settings = _settings.copyWith(fontSize: next),
                  ),
                ),

                AppSpacing.vLg,
                _PointSlider(
                  label: 'Margin',
                  value: _settings.effectiveMargin,
                  min: 18,
                  max: 108,
                  divisions: 10,
                  onChanged: (double next) => setState(
                    () => _settings = _settings.copyWith(marginPoints: next),
                  ),
                ),

                AppSpacing.vXl,
                const ToolNotice(
                  icon: Icons.description_rounded,
                  message:
                      'The result is A4, and as many pages as the text needs. '
                      'Line breaking is done by the same measurement that draws '
                      'the page, so nothing overflows the margin.',
                ),
              ],
            ),
    );
  }

  String get _summary {
    final TextSourceFormat? format = _format;
    if (format == null) return 'Choose a TXT, HTML or RTF file';
    return '${format.label} → PDF · ${_settings.describe()}';
  }

  Future<void> _convert() async {
    final File file = sourceFile!;
    final TextSourceFormat format = _format!;
    final TextToPdfSettings settings = _settings;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(conversionRepositoryProvider)
              .textToPdf(file, format, settings, onProgress: onProgress),
        );
  }
}

/// A slider over a measurement in PDF points, labelled in points.
///
/// Points rather than a "small / medium / large" scale because the two numbers
/// this controls — body size and margin — are ones anyone who has used a word
/// processor already has intuitions about, and hiding them behind adjectives
/// would make a 54pt margin impossible to ask for deliberately.
class _PointSlider extends StatelessWidget {
  const _PointSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final String reading = '${value.toStringAsFixed(0)}pt';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(label, style: context.texts.titleSmall)),
            Text(
              reading,
              style: context.texts.labelLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          label: reading,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
