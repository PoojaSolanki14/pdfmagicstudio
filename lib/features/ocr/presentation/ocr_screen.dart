import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/ocr_result.dart';
import '../providers/ocr_providers.dart';
import 'widgets/recognised_text_view.dart';

/// Reads the text out of a scanned document.
///
/// Two outcomes, and the screen is honest that they are different things: the
/// recognised text, which you can read, copy and share; and a *searchable copy*
/// of the PDF, which looks identical but can be searched in any reader. Most
/// apps conflate them and leave users unsure what they just got.
class OcrScreen extends ConsumerStatefulWidget {
  const OcrScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends ConsumerState<OcrScreen>
    with SingleSourceToolState<OcrScreen> {
  OcrScript _script = OcrScript.latin;

  @override
  void onSourceChanged(SourceDocument? source) {
    ref.read(ocrControllerProvider.notifier).reset();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;
    final OcrState ocr = ref.watch(ocrControllerProvider);

    ref.listen<OcrState>(ocrControllerProvider, (
      OcrState? previous,
      OcrState next,
    ) {
      if (next is OcrFailed) AppFeedback.failure(context, next.failure);
    });

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: switch (ocr) {
        OcrDone() => 'Save a searchable copy',
        _ => 'Read the text',
      },
      actionIcon: switch (ocr) {
        OcrDone() => Icons.save_alt_rounded,
        _ => Icons.text_fields_rounded,
      },
      onAction: doc == null || ocr.isRunning
          ? null
          : switch (ocr) {
              OcrDone(:final OcrResult result) => () => _saveSearchable(
                doc,
                result,
              ),
              _ => () => _run(doc),
            },
      summary: _summaryFor(doc, ocr),
      secondaryAction: ocr is OcrDone
          ? SecondaryButton(
              label: 'Run again',
              icon: Icons.refresh_rounded,
              onPressed: () => _run(doc!, force: true),
            )
          : null,
      onResultDismissed: () => ref.read(ocrControllerProvider.notifier).reset(),
      appBarActions: <Widget>[
        if (ocr is OcrDone)
          IconButton(
            tooltip: 'Copy all text',
            icon: const Icon(Icons.copy_all_rounded),
            onPressed: () => _copy(ocr.result.fullText),
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : _buildBody(doc, ocr),
    );
  }

  Widget _buildBody(SourceDocument doc, OcrState ocr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ToolSourceHeader(source: doc, onChange: chooseSource),
        ),
        if (ocr is! OcrDone)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _ScriptPicker(
              script: _script,
              onChanged: (OcrScript next) => setState(() => _script = next),
            ),
          ),
        Expanded(
          child: switch (ocr) {
            OcrDone(:final OcrResult result) => RecognisedTextView(
              result: result,
              onCopyBlock: _copy,
            ),
            OcrRunning() => const SizedBox.shrink(),
            _ => _Introduction(script: _script),
          },
        ),
      ],
    );
  }

  String _summaryFor(SourceDocument? doc, OcrState ocr) {
    if (doc == null) return 'Choose a scanned PDF to read';

    return switch (ocr) {
      OcrRunning(:final String label) => label,
      OcrFailed() => 'Nothing was recognised — try another script',
      OcrDone(:final OcrResult result) =>
        result.isLowConfidence
            ? '${result.wordCount} words · recognition was uncertain, check it'
            : '${result.wordCount} words from ${result.pageCount} '
                  '${result.pageCount == 1 ? 'page' : 'pages'}',
      OcrIdle() =>
        '${doc.pageCount} ${doc.pageCount == 1 ? 'page' : 'pages'} · '
            '${_script.label} script',
    };
  }

  Future<void> _run(SourceDocument doc, {bool force = false}) async {
    await ref
        .read(ocrControllerProvider.notifier)
        .run(doc, script: _script, force: force);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    AppFeedback.success(context, 'Copied to the clipboard');
  }

  /// Writes the recognised text back into the PDF as an invisible layer.
  Future<void> _saveSearchable(SourceDocument doc, OcrResult result) async {
    if (!_script.hasStandardPdfFont) {
      final bool proceed = await AppFeedback.confirm(
        context,
        title: 'Text layer may not embed',
        message:
            '${_script.label} needs a font this app does not yet embed, so the '
            'searchable copy may not carry the text correctly. The recognised '
            'text above is unaffected — you can copy or share it.',
        confirmLabel: 'Save anyway',
        icon: Icons.font_download_off_rounded,
      );
      if (!proceed || !mounted) return;
    }

    final List<TextLayerLine> lines = OcrController.toTextLayer(result);

    final PdfJobState outcome = await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .addTextLayer(doc, lines, onProgress: onProgress),
        );

    // Record that a searchable copy exists, so the viewer can stop offering it.
    final int? fileId = doc.libraryFileId;
    if (outcome is PdfJobSucceeded && fileId != null) {
      unawaited(ref.read(ocrRepositoryProvider).markEmbedded(fileId));
    }
  }
}

/// Which recogniser model to use.
///
/// A choice rather than auto-detection because ML Kit ships one model per
/// script family and running the wrong one returns confident nonsense rather
/// than an error — the failure is silent and the output looks plausible.
class _ScriptPicker extends StatelessWidget {
  const _ScriptPicker({required this.script, required this.onChanged});

  final OcrScript script;
  final ValueChanged<OcrScript> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Writing system',
          style: context.texts.labelLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        AppSpacing.vSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: OcrScript.values
              .map(
                (OcrScript value) => ChoiceChip(
                  label: Text(value.label),
                  selected: value == script,
                  onSelected: (bool _) => onChanged(value),
                ),
              )
              .toList(growable: false),
        ),
        AppSpacing.vSm,
        Text(
          script.description,
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction({required this.script});

  final OcrScript script;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Point(
            icon: Icons.content_copy_rounded,
            title: 'Text you can use',
            body:
                'Read, copy or share everything recognised, page by page or '
                'all at once.',
          ),
          const _Point(
            icon: Icons.search_rounded,
            title: 'A searchable copy',
            body:
                'Save a second PDF that looks identical but can be searched '
                'and selected in any reader.',
          ),
          _Point(
            icon: Icons.phone_android_rounded,
            title: 'Nothing leaves the device',
            body:
                'Recognition runs on this phone. The ${script.label} model is '
                'bundled with the app.',
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: AppRadii.rSm,
              color: context.colors.primary.withValues(alpha: 0.10),
            ),
            child: Icon(icon, size: 19, color: context.colors.primary),
          ),
          AppSpacing.hLg,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: context.texts.titleSmall),
                AppSpacing.vXxs,
                Text(
                  body,
                  style: context.texts.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
