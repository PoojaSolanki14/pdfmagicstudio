import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/page_selection.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/page_range_field.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/conversion.dart';
import '../providers/convert_providers.dart';
import 'widgets/choice_cards.dart';

/// Exports pages as image files.
///
/// The screen's job is to stop two surprises. The first is size: forty pages at
/// print resolution is most of a gigabyte, and the only warning most tools give
/// is a share sheet that fails. So the resolution options say what an A4 page
/// comes out as in pixels, and a large export at the highest setting says so
/// afterwards too.
///
/// The second is which direction the tool goes. "PDF to Image" and "Extract
/// Images" sound like the same thing and are not: this renders *pictures of the
/// pages*, and the other recovers the photographs embedded inside them. Someone
/// who wanted the second and ran the first gets forty page renders and no idea
/// why. The notice at the bottom names the other tool.
class PdfToImageScreen extends ConsumerStatefulWidget {
  const PdfToImageScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<PdfToImageScreen> createState() => _PdfToImageScreenState();
}

class _PdfToImageScreenState extends ConsumerState<PdfToImageScreen>
    with SingleSourceToolState<PdfToImageScreen> {
  ImageExportSettings _settings = const ImageExportSettings();

  /// Empty means every page, which is both the default and what most people
  /// want. A range is the exception, so it is behind a switch rather than a field
  /// the user has to fill in before the button works.
  PageSelection _selection = PageSelection.empty;
  bool _isRangeEnabled = false;

  /// True while the typed range does not parse. Distinct from an empty
  /// selection: "all pages" is a valid request and half-typed text is not.
  bool _isRangeInvalid = false;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _settings = const ImageExportSettings();
    _selection = PageSelection.empty;
    _isRangeEnabled = false;
    _isRangeInvalid = false;
  });

  /// The rasterisers take bytes and no password, so an unlocked-but-encrypted
  /// document still cannot be rendered. Named on the screen rather than
  /// discovered after pressing the button.
  bool get _isEncrypted => (source?.password ?? '').isNotEmpty;

  int get _pagesToExport {
    if (!_isRangeEnabled || _selection.isEmpty) return pageCount;
    return _selection.clampTo(pageCount).length;
  }

  bool get _canExport =>
      hasSource && !_isEncrypted && !_isRangeInvalid && _pagesToExport > 0;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Export images',
      actionIcon: Icons.photo_library_rounded,
      onAction: _canExport ? _export : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),

                if (_isEncrypted) ...<Widget>[
                  AppSpacing.vXl,
                  const ToolNotice(
                    icon: Icons.lock_rounded,
                    isWarning: true,
                    message:
                        'This document is protected, and a page cannot be '
                        'rendered from encrypted bytes even with the password. '
                        'Remove the password with Unlock first, then come back.',
                  ),
                ],

                AppSpacing.vXl,
                Text('Format', style: context.texts.titleSmall),
                AppSpacing.vSm,
                ChoiceCardList<ImageFormat>(
                  selected: _settings.format,
                  onSelected: (ImageFormat format) => setState(
                    () => _settings = _settings.copyWith(format: format),
                  ),
                  options: <ChoiceOption<ImageFormat>>[
                    for (final ImageFormat format in ImageFormat.values)
                      ChoiceOption<ImageFormat>(
                        value: format,
                        label: format.label,
                        badge: '.${format.extension}',
                        detail: format.detail,
                      ),
                  ],
                ),

                AppSpacing.vXl,
                Text('Resolution', style: context.texts.titleSmall),
                AppSpacing.vSm,
                ChoiceCardList<ImageResolution>(
                  selected: _settings.resolution,
                  onSelected: (ImageResolution resolution) => setState(
                    () =>
                        _settings = _settings.copyWith(resolution: resolution),
                  ),
                  options: <ChoiceOption<ImageResolution>>[
                    for (final ImageResolution r in ImageResolution.values)
                      ChoiceOption<ImageResolution>(
                        value: r,
                        label: r.label,
                        badge: '${r.dpi} dpi',
                        detail: r.detail,
                      ),
                  ],
                ),

                if (_settings.isQualityApplied) ...<Widget>[
                  AppSpacing.vXl,
                  _QualitySlider(
                    quality: _settings.effectiveQuality,
                    onChanged: (int quality) => setState(
                      () => _settings = _settings.copyWith(quality: quality),
                    ),
                  ),
                ],

                AppSpacing.vMd,
                SwitchListTile(
                  value: _settings.greyscale,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Drop colour'),
                  subtitle: Text(
                    'Smaller files, and the right choice for anything that is '
                    'really black text on white paper.',
                    style: context.texts.bodySmall,
                  ),
                  onChanged: (bool next) => setState(
                    () => _settings = _settings.copyWith(greyscale: next),
                  ),
                ),

                SwitchListTile(
                  value: _isRangeEnabled,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Only some pages'),
                  subtitle: Text(
                    _isRangeEnabled
                        ? 'Type the pages you want.'
                        : 'Every one of the $pageCount pages will be exported.',
                    style: context.texts.bodySmall,
                  ),
                  onChanged: (bool next) => setState(() {
                    _isRangeEnabled = next;
                    if (!next) {
                      _selection = PageSelection.empty;
                      _isRangeInvalid = false;
                    }
                  }),
                ),

                if (_isRangeEnabled) ...<Widget>[
                  AppSpacing.vSm,
                  PageRangeField(
                    pageCount: doc.pageCount,
                    label: 'Pages to export',
                    onChanged: (PageSelection? next) => setState(() {
                      _isRangeInvalid = next == null;
                      _selection = next ?? PageSelection.empty;
                    }),
                  ),
                ],

                AppSpacing.vXl,
                const ToolNotice(
                  icon: Icons.info_rounded,
                  message:
                      'This makes a picture of each page — everything on it, '
                      'exactly as it looks. To pull out the photographs that '
                      'are embedded inside the document instead, at their own '
                      'resolution, use Extract Images.',
                ),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to export';
    if (_isEncrypted) return 'Unlock this document first';
    if (_isRangeInvalid) return 'That page range could not be read';
    if (_pagesToExport == 0) return 'No pages in range';

    final int count = _pagesToExport;
    return '$count ${count == 1 ? 'image' : 'images'} · '
        '${_settings.describe()}';
  }

  Future<void> _export() async {
    final SourceDocument doc = source!;
    final ImageExportSettings settings = _settings;
    final PageSelection selection = _isRangeEnabled
        ? _selection
        : PageSelection.empty;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          // Images do not belong in a PDF library. They go to the output folder
          // and the result sheet offers Open and Share; cataloguing forty JPEGs
          // would bury the documents the Files tab exists to show.
          saveToLibrary: false,
          operation: (JobProgressCallback onProgress) => ref
              .read(conversionRepositoryProvider)
              .pdfToImages(
                doc,
                settings,
                selection: selection,
                onProgress: onProgress,
              ),
        );
  }
}

/// JPEG quality, with the two ends named rather than only numbered.
class _QualitySlider extends StatelessWidget {
  const _QualitySlider({required this.quality, required this.onChanged});

  final int quality;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('JPEG quality', style: context.texts.titleSmall),
            ),
            Text(
              '$quality',
              style: context.texts.labelLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: quality.toDouble(),
          min: 40,
          max: 100,
          divisions: 12,
          label: '$quality',
          onChanged: (double next) => onChanged(next.round()),
        ),
        Text(
          quality >= 90
              ? 'Near-perfect, and files to match.'
              : quality >= 70
              ? 'The usual compromise — no visible loss on a page of text.'
              : 'Noticeably soft on small text. Fine for a quick look.',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
