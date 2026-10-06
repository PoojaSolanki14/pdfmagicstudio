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
import '../../files/domain/library_repository.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';

/// Which markup a text selection produces.
enum MarkupStyle {
  highlight('Highlight', Icons.format_color_fill_rounded),
  underline('Underline', Icons.format_underlined_rounded),
  strikethrough('Strikethrough', Icons.format_strikethrough_rounded),
  squiggly('Squiggly', Icons.waves_rounded);

  const MarkupStyle(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Highlight, underline and annotate text, and leave notes.
///
/// Unlike the drawing tools, this produces *real PDF annotation objects*:
/// a highlight created here is a `/Highlight` that any reader can select,
/// re-colour or delete, and that carries the text it covers. That is what
/// people expect from highlighting, and it is why this tool goes through the
/// viewer rather than through the stamping engine.
///
/// The consequence is that markup needs a text layer to attach to. A scan has
/// none until OCR has run, so this screen says so rather than letting the user
/// drag across a page and wonder why nothing selects.
class AnnotateScreen extends ConsumerStatefulWidget {
  const AnnotateScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<AnnotateScreen> createState() => _AnnotateScreenState();
}

class _AnnotateScreenState extends ConsumerState<AnnotateScreen>
    with SingleSourceToolState<AnnotateScreen> {
  final PdfViewerController _controller = PdfViewerController();

  // `getSelectedTextLines` lives on the viewer's State, not on the controller,
  // so the widget has to be reachable by key as well as by controller.
  final GlobalKey<SfPdfViewerState> _viewerKey = GlobalKey<SfPdfViewerState>();

  MarkupStyle _style = MarkupStyle.highlight;
  Color _colour = const Color(0xFFFFEB3B);
  int _markCount = 0;
  bool _isSaving = false;
  bool _hasSelection = false;

  static const List<Color> _palette = <Color>[
    Color(0xFFFFEB3B),
    Color(0xFF4CAF50),
    Color(0xFF2196F3),
    Color(0xFFE91E63),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _markCount = 0;
    _hasSelection = false;
  });

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Save annotated copy',
      actionIcon: Icons.save_alt_rounded,
      onAction: doc == null || _markCount == 0 || _isSaving
          ? null
          : () => _save(doc),
      summary: _summaryFor(doc),
      onResultDismissed: () => setState(() => _markCount = 0),
      appBarActions: <Widget>[
        if (doc != null)
          IconButton(
            tooltip: 'Remove all annotations',
            icon: const Icon(Icons.layers_clear_rounded),
            onPressed: _markCount == 0 ? null : _clearAll,
          ),
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              children: <Widget>[
                Expanded(child: _buildViewer(doc)),
                _MarkupBar(
                  style: _style,
                  colour: _colour,
                  palette: _palette,
                  hasSelection: _hasSelection,
                  onStyleChanged: (MarkupStyle next) =>
                      setState(() => _style = next),
                  onColourChanged: (Color next) =>
                      setState(() => _colour = next),
                  onApply: _applyToSelection,
                  onAddNote: _addNote,
                ),
              ],
            ),
    );
  }

  Widget _buildViewer(SourceDocument doc) {
    return SfPdfViewer.file(
      doc.file,
      key: _viewerKey,
      controller: _controller,
      // The viewer's own menu duplicates what the bar below offers and cannot
      // be styled to match, so selection is surfaced through our own controls.
      canShowTextSelectionMenu: false,
      onTextSelectionChanged: (PdfTextSelectionChangedDetails details) {
        final bool has = details.selectedText?.isNotEmpty ?? false;
        if (has != _hasSelection) setState(() => _hasSelection = has);
      },
      onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
        AppFeedback.error(context, details.description);
      },
    );
  }

  String _summaryFor(SourceDocument? doc) {
    if (doc == null) return 'Choose a PDF to annotate';
    if (_markCount == 0) {
      return _hasSelection
          ? 'Choose a style to mark the selected text'
          : 'Select text on the page, or add a note';
    }
    return '$_markCount ${_markCount == 1 ? 'annotation' : 'annotations'} '
        'added';
  }

  /// Turns the current text selection into an annotation.
  void _applyToSelection() {
    final List<PdfTextLine> lines =
        _viewerKey.currentState?.getSelectedTextLines() ??
        const <PdfTextLine>[];

    if (lines.isEmpty) {
      // Almost always a scan: no text layer, so nothing can be selected.
      AppFeedback.info(
        context,
        'No text was selected. If this is a scan, run OCR on it first so the '
        'text can be selected.',
      );
      return;
    }

    final Annotation annotation = switch (_style) {
      MarkupStyle.highlight => HighlightAnnotation(textBoundsCollection: lines),
      MarkupStyle.underline => UnderlineAnnotation(textBoundsCollection: lines),
      MarkupStyle.strikethrough => StrikethroughAnnotation(
        textBoundsCollection: lines,
      ),
      MarkupStyle.squiggly => SquigglyAnnotation(textBoundsCollection: lines),
    };

    _controller
      ..addAnnotation(annotation..color = _colour)
      ..clearSelection();

    setState(() {
      _markCount = _controller.getAnnotations().length;
      _hasSelection = false;
    });
    ref.read(hapticServiceProvider).selection();
  }

  Future<void> _addNote() async {
    final TextEditingController controller = TextEditingController();

    final String? note = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Add a note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'The note appears as a marker on the page',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (note == null || note.trim().isEmpty || !mounted) return;

    // Placed near the top of the page in view. The viewer has no "where did
    // the user tap" hook for notes, so a predictable spot beats a random one —
    // and the marker can be dragged afterwards.
    _controller.addAnnotation(
      StickyNoteAnnotation(
        pageNumber: _controller.pageNumber,
        text: note.trim(),
        position: const Offset(40, 40),
        icon: PdfStickyNoteIcon.comment,
      )..color = _colour,
    );

    setState(() => _markCount = _controller.getAnnotations().length);
  }

  Future<void> _clearAll() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Remove all annotations?',
      message: 'Every highlight and note you have added will be removed.',
      confirmLabel: 'Remove',
      isDestructive: true,
      icon: Icons.layers_clear_rounded,
    );
    if (!confirmed || !mounted) return;

    _controller.removeAllAnnotations();
    setState(() => _markCount = 0);
  }

  /// Writes the annotated document out as a new file.
  ///
  /// This does not go through `PdfJobController`: the annotated bytes come
  /// from the viewer widget, which lives on the platform thread and cannot be
  /// reached from an isolate. The save is a widget call plus a file write, so
  /// the busy state is local.
  Future<void> _save(SourceDocument doc) async {
    setState(() => _isSaving = true);

    try {
      final List<int> bytes = await _controller.saveDocument();
      final FileSystemService fileSystem = ref.read(fileSystemServiceProvider);
      final File target = fileSystem.outputFile(
        '${doc.displayName} — annotated',
      );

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
      setState(() => _markCount = 0);
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppFeedback.failure(
        context,
        StorageFailure(
          message: 'The annotated copy could not be saved.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Style, colour, and the two actions.
class _MarkupBar extends StatelessWidget {
  const _MarkupBar({
    required this.style,
    required this.colour,
    required this.palette,
    required this.hasSelection,
    required this.onStyleChanged,
    required this.onColourChanged,
    required this.onApply,
    required this.onAddNote,
  });

  final MarkupStyle style;
  final Color colour;
  final List<Color> palette;
  final bool hasSelection;
  final ValueChanged<MarkupStyle> onStyleChanged;
  final ValueChanged<Color> onColourChanged;
  final VoidCallback onApply;
  final VoidCallback onAddNote;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                for (final MarkupStyle value in MarkupStyle.values)
                  Tooltip(
                    message: value.label,
                    child: IconButton(
                      onPressed: () => onStyleChanged(value),
                      isSelected: value == style,
                      icon: Icon(value.icon, size: 20),
                      color: value == style
                          ? context.colors.primary
                          : context.colors.onSurfaceVariant,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                const Spacer(),
                for (final Color swatch in palette)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.xs),
                    child: InkWell(
                      onTap: () => onColourChanged(swatch),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: swatch,
                          border: Border.all(
                            color: swatch == colour
                                ? context.colors.primary
                                : context.colors.outlineVariant,
                            width: swatch == colour ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AppSpacing.vSm,
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onApply,
                    icon: Icon(style.icon, size: 18),
                    label: Text(
                      hasSelection
                          ? 'Apply ${style.label.toLowerCase()}'
                          : 'Select text first',
                    ),
                  ),
                ),
                AppSpacing.hMd,
                OutlinedButton.icon(
                  onPressed: onAddNote,
                  icon: const Icon(Icons.sticky_note_2_rounded, size: 18),
                  label: const Text('Note'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
