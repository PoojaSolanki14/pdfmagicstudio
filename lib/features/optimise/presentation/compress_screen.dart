import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../pdf_operations/domain/compression.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/compression_level_picker.dart';

/// Makes a document smaller, and is explicit about what that costs.
///
/// Most compressors offer "low / medium / high" and let the user discover
/// afterwards that their contract is now a stack of photographs. The mechanism
/// is the thing that matters here, so the level list names it, and choosing
/// anything but lossless raises a notice that says plainly what will stop
/// working — searching, selecting, copying, and the annotations already on the
/// page.
///
/// The one number the screen does not show is a predicted output size. It
/// cannot be known without doing the work, it depends entirely on what is
/// inside the document, and a figure that turns out wrong is worse than no
/// figure at all. Each level says what it typically achieves instead.
class CompressScreen extends ConsumerStatefulWidget {
  const CompressScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends ConsumerState<CompressScreen>
    with SingleSourceToolState<CompressScreen> {
  CompressionSettings _settings = const CompressionSettings();

  @override
  void onSourceChanged(SourceDocument? source) =>
      setState(() => _settings = const CompressionSettings());

  /// True when the chosen document cannot take the lossy path.
  ///
  /// The rasterisers accept bytes and no password, so an encrypted document
  /// cannot be redrawn even once the user has unlocked it here. Saying so on
  /// the level itself — rather than after they press the button — is the
  /// difference between a limitation and a bug.
  bool get _lossyIsUnavailable => (source?.password ?? '').isNotEmpty;

  bool get _canCompress =>
      hasSource && !(_settings.isLossy && _lossyIsUnavailable);

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Compress',
      actionIcon: Icons.compress_rounded,
      onAction: _canCompress ? _compress : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vXl,

                Text('How hard to try', style: context.texts.titleSmall),
                AppSpacing.vSm,
                CompressionLevelPicker(
                  selected: _settings.level,
                  lossyIsUnavailable: _lossyIsUnavailable,
                  onSelected: (CompressionLevel level) => setState(
                    () => _settings = _settings.copyWith(level: level),
                  ),
                ),

                if (_settings.isLossy) ...<Widget>[
                  AppSpacing.vXl,
                  const _RebuildNotice(),
                  AppSpacing.vMd,
                  SwitchListTile(
                    value: _settings.greyscale,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Drop colour'),
                    subtitle: Text(
                      'Smaller again on anything that is really black text on '
                      'white paper.',
                      style: context.texts.bodySmall,
                    ),
                    onChanged: (bool next) => setState(
                      () => _settings = _settings.copyWith(greyscale: next),
                    ),
                  ),
                ],

                AppSpacing.vMd,
                SwitchListTile(
                  value: _settings.stripMetadata,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Remove the document properties'),
                  subtitle: Text(
                    'Clears the title, author, subject and keywords. Barely a '
                    'saving — it is here because people compressing a document '
                    'to send it out often want their name off it too.',
                    style: context.texts.bodySmall,
                  ),
                  onChanged: (bool next) => setState(
                    () => _settings = _settings.copyWith(stripMetadata: next),
                  ),
                ),
              ],
            ),
    );
  }

  String get _summary {
    final SourceDocument? doc = source;
    if (doc == null) return 'Choose a PDF to shrink';
    if (_settings.isLossy && _lossyIsUnavailable) {
      return 'Unlock this document first, or choose Lossless.';
    }
    return '${doc.sizeBytes.asFileSize} · ${_settings.level.expectation}';
  }

  Future<void> _compress() async {
    final SourceDocument doc = source!;
    final CompressionSettings settings = _settings;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .compress(doc, settings, onProgress: onProgress),
        );
  }
}

/// What the lossy path takes away, before it is taken away.
class _RebuildNotice extends StatelessWidget {
  const _RebuildNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.errorContainer.withValues(alpha: 0.35),
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.image_rounded,
            size: 20,
            color: context.colors.onSurfaceVariant,
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'Every page becomes a picture of itself. The document will look '
              'the same and will no longer be text: nothing in it can be '
              'searched, selected or copied afterwards, and its links, '
              'bookmarks and annotations do not survive. The original is left '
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
