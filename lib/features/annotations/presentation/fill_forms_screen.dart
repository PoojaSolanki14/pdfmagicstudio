import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/error/failure.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/domain/library_repository.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';

/// Completes the interactive fields of an AcroForm PDF.
///
/// The whole tool depends on the document actually having form fields. Most
/// PDFs people call "forms" are flat scans of paper with no fields at all, and
/// the single most useful thing this screen does is say so immediately and
/// point at the tool that *will* work — rather than showing a viewer where
/// nothing is tappable and leaving the user to conclude the app is broken.
class FillFormsScreen extends ConsumerStatefulWidget {
  const FillFormsScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<FillFormsScreen> createState() => _FillFormsScreenState();
}

class _FillFormsScreenState extends ConsumerState<FillFormsScreen>
    with SingleSourceToolState<FillFormsScreen> {
  final PdfViewerController _controller = PdfViewerController();

  /// Null until the document has loaded and been inspected.
  int? _fieldCount;
  bool _isSaving = false;

  /// True once a field has actually been changed, so Save is not offered on a
  /// form the user has only looked at.
  bool _hasEdits = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _fieldCount = null;
    _hasEdits = false;
  });

  bool get _hasFields => (_fieldCount ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Save filled copy',
      actionIcon: Icons.save_alt_rounded,
      onAction: doc == null || !_hasFields || !_hasEdits || _isSaving
          ? null
          : () => _save(doc),
      summary: _summaryFor(doc),
      appBarActions: <Widget>[
        if (_hasFields)
          IconButton(
            tooltip: 'Clear every field',
            icon: const Icon(Icons.backspace_rounded),
            onPressed: _clear,
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Stack(
              children: <Widget>[
                Positioned.fill(child: _buildViewer(doc)),
                if (_fieldCount == 0)
                  Positioned.fill(child: _NoFieldsOverlay(tool: widget.tool)),
              ],
            ),
    );
  }

  Widget _buildViewer(SourceDocument doc) {
    return SfPdfViewer.file(
      doc.file,
      controller: _controller,
      onDocumentLoaded: (PdfDocumentLoadedDetails details) {
        final List<PdfFormField> fields = _controller.getFormFields();
        setState(() => _fieldCount = fields.length);
        // Open on the first page that actually has something to fill in, so a
        // twenty-page contract does not start on its cover.
        if (fields.isNotEmpty) {
          _controller.jumpToPage(fields.first.pageNumber);
        }
      },
      onFormFieldValueChanged: (PdfFormFieldValueChangedDetails details) {
        if (!_hasEdits) setState(() => _hasEdits = true);
      },
      onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
        setState(() => _fieldCount = 0);
        AppFeedback.error(context, details.description);
      },
    );
  }

  String _summaryFor(SourceDocument? doc) {
    if (doc == null) return 'Choose a PDF form to fill in';
    return switch (_fieldCount) {
      null => 'Looking for form fields…',
      0 => 'This document has no fillable fields',
      final int count =>
        _hasEdits
            ? '$count ${count == 1 ? 'field' : 'fields'} · ready to save'
            : 'Tap a field to fill it · $count '
                  '${count == 1 ? 'field' : 'fields'}',
    };
  }

  Future<void> _clear() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Clear every field?',
      message: 'Everything you have entered on this form will be removed.',
      confirmLabel: 'Clear',
      isDestructive: true,
      icon: Icons.backspace_rounded,
    );
    if (!confirmed || !mounted) return;

    _controller.clearFormData();
    setState(() => _hasEdits = false);
  }

  /// Writes the filled form out as a new document.
  ///
  /// Like the annotate tool, this goes through the viewer rather than an
  /// isolate: the entered values live in the widget, not on disk.
  Future<void> _save(SourceDocument doc) async {
    setState(() => _isSaving = true);

    try {
      final List<int> bytes = await _controller.saveDocument();
      final FileSystemService fileSystem = ref.read(fileSystemServiceProvider);
      final File target = fileSystem.outputFile('${doc.displayName} — filled');

      await target.writeAsBytes(Uint8List.fromList(bytes), flush: true);

      final ImportOutcome outcome = await ref
          .read(libraryActionsProvider.notifier)
          .importFiles(
            <File>[target],
            origin: FileOriginHint.generated,
            producedByToolId: widget.tool.id,
          );

      if (!mounted) return;
      setState(() => _isSaving = false);
      AppFeedback.success(
        context,
        outcome.imported.isEmpty
            ? 'Saved to your device'
            : 'Saved to your library',
      );
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppFeedback.failure(
        context,
        StorageFailure(
          message: 'The filled copy could not be saved.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Covers the viewer when the document turns out to have no fields.
///
/// Kept as an overlay rather than replacing the viewer so the user can still
/// see the document they chose and confirm it is the one they meant.
class _NoFieldsOverlay extends StatelessWidget {
  const _NoFieldsOverlay({required this.tool});

  final PdfTool tool;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surface.withValues(alpha: 0.94),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EmptyStateView(
          icon: Icons.checklist_rtl_rounded,
          title: 'No fillable fields',
          message:
              'This PDF has no interactive form fields — it is most likely a '
              'scan or a flat export. Use Add Text or Sign PDF to write '
              'directly onto the page instead.',
          accent: tool.accent,
        ),
      ),
    );
  }
}
