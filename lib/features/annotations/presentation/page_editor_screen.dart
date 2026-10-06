import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../pdf_operations/data/page_raster_service.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../data/signature_store.dart';
import '../domain/annotation_layer.dart';
import '../domain/placed_element.dart';
import '../providers/annotation_providers.dart';
import 'widgets/editor_toolbar.dart';
import 'widgets/element_painter.dart';
import 'widgets/signature_sheet.dart';

/// The mode the editor opens in, which is what distinguishes the three tools
/// that share this screen.
enum EditorMode {
  draw('Draw & Shapes'),
  text('Add Text'),
  sign('Sign PDF');

  const EditorMode(this.label);

  final String label;
}

/// Places marks on a page and burns them into the PDF.
///
/// Draw, add-text and sign are the same screen with a different starting tool.
/// They share a canvas, a selection model, an undo stack and a save path;
/// splitting them into three would triple the surface area of the hardest part
/// of this phase to get right — the gesture handling — for no user benefit.
class PageEditorScreen extends ConsumerStatefulWidget {
  const PageEditorScreen({required this.tool, required this.mode, super.key});

  final PdfTool tool;
  final EditorMode mode;

  @override
  ConsumerState<PageEditorScreen> createState() => _PageEditorScreenState();
}

class _PageEditorScreenState extends ConsumerState<PageEditorScreen>
    with SingleSourceToolState<PageEditorScreen> {
  late EditorTool _tool = switch (widget.mode) {
    EditorMode.draw => EditorTool.pen,
    EditorMode.text => EditorTool.text,
    EditorMode.sign => EditorTool.signature,
  };

  int _pageIndex = 0;
  int _colour = 0xFFD32F2F;
  double _strokeWidth = 0.004;
  ShapeKind _shapeKind = ShapeKind.rectangle;

  /// The element being drawn by the gesture in flight.
  String? _drawingId;

  /// Where a drag started, so movement is reported as a delta.
  Offset? _dragAnchor;

  RasteredPage? _page;
  final Map<String, ui.Image> _stampImages = <String, ui.Image>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(annotationControllerProvider.notifier).reset();
    });
  }

  @override
  void onSourceChanged(SourceDocument? source) {
    ref.read(annotationControllerProvider.notifier).reset();
    setState(() {
      _pageIndex = 0;
      _page = null;
      _stampImages.clear();
    });
    unawaited(_loadPage());
  }

  Future<void> _loadPage() async {
    final SourceDocument? doc = source;
    if (doc == null) return;

    final RasteredPage? rendered = await ref
        .read(pageRasterServiceProvider)
        .page(doc.file, _pageIndex);

    if (!mounted) return;
    setState(() => _page = rendered);
  }

  /// Decodes a signature so the painter can draw it synchronously.
  Future<void> _cacheStamp(String path) async {
    if (_stampImages.containsKey(path)) return;
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(
        await File(path).readAsBytes(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      if (!mounted) return;
      setState(() => _stampImages[path] = frame.image);
    } catch (_) {
      // The painter falls back to an outline placeholder.
    }
  }

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;
    final AnnotationSession session = ref.watch(annotationControllerProvider);

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Save changes',
      actionIcon: Icons.check_rounded,
      onAction: session.layer.isEmpty || doc == null ? null : _save,
      summary: _summaryFor(doc, session),
      onResultDismissed: () {
        ref.read(annotationControllerProvider.notifier).reset();
        setState(() {});
      },
      appBarActions: <Widget>[
        if (doc != null) ...<Widget>[
          IconButton(
            tooltip: 'Undo',
            icon: const Icon(Icons.undo_rounded),
            onPressed: session.canUndo
                ? ref.read(annotationControllerProvider.notifier).undo
                : null,
          ),
          IconButton(
            tooltip: 'Clear this page',
            icon: const Icon(Icons.layers_clear_rounded),
            onPressed: session.layer.onPage(_pageIndex).isEmpty
                ? null
                : () => ref
                      .read(annotationControllerProvider.notifier)
                      .clearPage(_pageIndex),
          ),
        ],
      ],
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : _buildEditor(doc, session),
    );
  }

  Widget _buildEditor(SourceDocument doc, AnnotationSession session) {
    return Column(
      children: <Widget>[
        Expanded(child: _buildCanvas(doc, session)),
        _PageStrip(
          pageIndex: _pageIndex,
          pageCount: doc.pageCount,
          markedPages: session.layer.touchedPages,
          onChanged: (int next) {
            setState(() {
              _pageIndex = next;
              _page = null;
            });
            ref.read(annotationControllerProvider.notifier).select(null);
            unawaited(_loadPage());
          },
        ),
        EditorToolbar(
          mode: widget.mode,
          tool: _tool,
          colour: _colour,
          strokeWidth: _strokeWidth,
          shapeKind: _shapeKind,
          selected: session.selected,
          onToolChanged: (EditorTool next) => setState(() => _tool = next),
          onColourChanged: _onColourChanged,
          onStrokeChanged: (double next) => setState(() => _strokeWidth = next),
          onShapeChanged: (ShapeKind next) => setState(() => _shapeKind = next),
          onDeleteSelected: _deleteSelected,
          onEditText: _editSelectedText,
          onPickSignature: _placeSignature,
        ),
      ],
    );
  }

  Widget _buildCanvas(SourceDocument doc, AnnotationSession session) {
    final RasteredPage? page = _page;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AspectRatio(
          aspectRatio: page?.aspectRatio ?? 0.707,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: context.colors.outlineVariant),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: context.colors.shadow.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: page == null
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                  )
                : LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                          final Size canvas = constraints.biggest;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (TapUpDetails d) =>
                                _onTap(d.localPosition, canvas),
                            onPanStart: (DragStartDetails d) =>
                                _onPanStart(d.localPosition, canvas),
                            onPanUpdate: (DragUpdateDetails d) =>
                                _onPanUpdate(d.localPosition, canvas),
                            onPanEnd: (DragEndDetails _) => _onPanEnd(),
                            child: Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                Image.memory(
                                  page.png,
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                ),
                                CustomPaint(
                                  painter: ElementPainter(
                                    layer: session.layer,
                                    pageIndex: _pageIndex,
                                    selectedId: session.selectedId,
                                    stampImages: _stampImages,
                                    handleColour: context.colors.primary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                  ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Gestures
  // -------------------------------------------------------------------------
  //
  // Everything is converted to normalised coordinates at the boundary, so no
  // handler below deals in pixels.

  Offset _normalise(Offset local, Size canvas) => Offset(
    (local.dx / canvas.width).clamp(0.0, 1.0),
    (local.dy / canvas.height).clamp(0.0, 1.0),
  );

  void _onTap(Offset local, Size canvas) {
    final Offset point = _normalise(local, canvas);
    final AnnotationController controller = ref.read(
      annotationControllerProvider.notifier,
    );
    final AnnotationSession session = ref.read(annotationControllerProvider);

    // Selecting always wins over creating: tapping something that is already
    // there means "I want that one", never "put another on top of it".
    final PlacedElement? hit = session.layer.hitTest(_pageIndex, point);
    if (hit != null) {
      controller.select(hit.id == session.selectedId ? null : hit.id);
      return;
    }

    switch (_tool) {
      case EditorTool.text:
        final TextBoxElement box = controller.newTextBox(
          pageIndex: _pageIndex,
          at: point,
          colour: _colour,
        );
        controller.add(box);
        unawaited(_promptForText(box));
      case EditorTool.signature:
        unawaited(_placeSignature(at: point));
      case EditorTool.pen:
      case EditorTool.shape:
        controller.select(null);
    }
  }

  void _onPanStart(Offset local, Size canvas) {
    final Offset point = _normalise(local, canvas);
    final AnnotationController controller = ref.read(
      annotationControllerProvider.notifier,
    );
    final AnnotationSession session = ref.read(annotationControllerProvider);

    // Dragging a selected element moves it. Checked first so a user adjusting
    // a signature does not draw a line across it.
    final PlacedElement? selected = session.selected;
    if (selected != null &&
        selected.pageIndex == _pageIndex &&
        selected.bounds.inflate(0.02).contains(point)) {
      controller.beginGesture();
      _dragAnchor = point;
      return;
    }

    switch (_tool) {
      case EditorTool.pen:
        final InkElement ink = controller.newInk(
          pageIndex: _pageIndex,
          start: point,
          colour: _colour,
          strokeWidth: _strokeWidth,
        );
        controller.add(ink);
        _drawingId = ink.id;
      case EditorTool.shape:
        final ShapeElement shape = controller.newShape(
          pageIndex: _pageIndex,
          kind: _shapeKind,
          start: point,
          colour: _colour,
          strokeWidth: _strokeWidth,
        );
        controller.add(shape);
        _drawingId = shape.id;
      case EditorTool.text:
      case EditorTool.signature:
        break;
    }
  }

  void _onPanUpdate(Offset local, Size canvas) {
    final Offset point = _normalise(local, canvas);
    final AnnotationController controller = ref.read(
      annotationControllerProvider.notifier,
    );
    final AnnotationSession session = ref.read(annotationControllerProvider);

    final Offset? anchor = _dragAnchor;
    if (anchor != null) {
      final PlacedElement? selected = session.selected;
      if (selected == null) return;
      controller.amend(selected.movedBy(point - anchor));
      _dragAnchor = point;
      return;
    }

    final String? drawingId = _drawingId;
    if (drawingId == null) return;

    final PlacedElement? current = session.layer.byId(drawingId);
    switch (current) {
      case InkElement():
        controller.amend(current.extendedTo(point));
      case ShapeElement():
        controller.amend(
          current.copyWith(end: PlacedElement.clampPoint(point)),
        );
      case TextBoxElement():
      case StampElement():
      case null:
        break;
    }
  }

  void _onPanEnd() {
    // A shape dragged to nothing is a stray tap, not a mark.
    final String? drawingId = _drawingId;
    if (drawingId != null) {
      final PlacedElement? drawn = ref
          .read(annotationControllerProvider)
          .layer
          .byId(drawingId);
      if (drawn is ShapeElement && (drawn.start - drawn.end).distance < 0.005) {
        ref.read(annotationControllerProvider.notifier).remove(drawingId);
      }
    }

    _drawingId = null;
    _dragAnchor = null;
  }

  // -------------------------------------------------------------------------
  // Element actions
  // -------------------------------------------------------------------------

  void _onColourChanged(int argb) {
    setState(() => _colour = argb);

    // Recolour the selection too, so the swatch acts on what is selected
    // rather than only on the next thing drawn.
    final PlacedElement? selected = ref
        .read(annotationControllerProvider)
        .selected;
    if (selected != null && selected is! StampElement) {
      ref
          .read(annotationControllerProvider.notifier)
          .update(selected.withColour(argb));
    }
  }

  void _deleteSelected() {
    final String? id = ref.read(annotationControllerProvider).selectedId;
    if (id != null) {
      ref.read(annotationControllerProvider.notifier).remove(id);
    }
  }

  Future<void> _editSelectedText() async {
    final PlacedElement? selected = ref
        .read(annotationControllerProvider)
        .selected;
    if (selected is TextBoxElement) await _promptForText(selected);
  }

  /// Text is typed in a dialog rather than inline on the canvas.
  ///
  /// An inline editor over a zoomable page means fighting the keyboard for
  /// space on a phone and re-implementing selection handles over a transformed
  /// canvas. A dialog is unglamorous and works everywhere.
  Future<void> _promptForText(TextBoxElement box) async {
    final TextEditingController controller = TextEditingController(
      text: box.text,
    );

    final String? typed = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Text'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          minLines: 1,
          decoration: const InputDecoration(
            hintText: 'Type what should appear on the page',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Done'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (typed == null || !mounted) return;

    final AnnotationController annotations = ref.read(
      annotationControllerProvider.notifier,
    );

    // An empty box left empty is an abandoned placeholder, not a mark.
    if (typed.trim().isEmpty) {
      annotations.remove(box.id);
      return;
    }

    // Grow the box to fit what was typed, so the preview and the written page
    // both show all of it.
    final int lines = typed.split('\n').length;
    annotations.update(
      box.copyWith(
        text: typed,
        rect: Rect.fromLTWH(
          box.rect.left,
          box.rect.top,
          box.rect.width,
          (box.fontSize * 1.4 * lines).clamp(box.fontSize * 1.4, 0.9),
        ),
      ),
    );
  }

  Future<void> _placeSignature({Offset? at}) async {
    final SavedSignature? signature = await SignatureSheet.pick(context);
    if (signature == null || !mounted) return;

    await _cacheStamp(signature.path);
    if (!mounted) return;

    ref
        .read(annotationControllerProvider.notifier)
        .add(
          ref
              .read(annotationControllerProvider.notifier)
              .newStamp(
                pageIndex: _pageIndex,
                at: at ?? const Offset(0.5, 0.75),
                imagePath: signature.path,
                aspectRatio: signature.aspectRatio,
              ),
        );

    setState(() => _tool = EditorTool.signature);
  }

  // -------------------------------------------------------------------------

  String _summaryFor(SourceDocument? doc, AnnotationSession session) {
    if (doc == null) return 'Choose a PDF to mark up';
    if (session.layer.isEmpty) {
      return switch (_tool) {
        EditorTool.pen => 'Draw on the page with your finger',
        EditorTool.shape => 'Drag to draw a ${_shapeKind.label.toLowerCase()}',
        EditorTool.text => 'Tap the page to add text',
        EditorTool.signature => 'Tap the page to place your signature',
      };
    }

    final int marks = session.layer.length;
    final int pages = session.layer.touchedPages.length;
    return '$marks ${marks == 1 ? 'mark' : 'marks'} on $pages '
        '${pages == 1 ? 'page' : 'pages'}';
  }

  Future<void> _save() async {
    final SourceDocument doc = source!;
    final List<StampMark> marks = ref
        .read(annotationControllerProvider.notifier)
        .toMarks();

    if (marks.isEmpty) {
      AppFeedback.warning(context, 'There is nothing to save yet.');
      return;
    }

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .stamp(
                doc,
                marks,
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// Page navigation, with a dot marking pages that already carry marks.
class _PageStrip extends StatelessWidget {
  const _PageStrip({
    required this.pageIndex,
    required this.pageCount,
    required this.markedPages,
    required this.onChanged,
  });

  final int pageIndex;
  final int pageCount;
  final List<int> markedPages;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          IconButton(
            tooltip: 'Previous page',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: pageIndex > 0 ? () => onChanged(pageIndex - 1) : null,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Page ${pageIndex + 1} of $pageCount',
                style: context.texts.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              if (markedPages.contains(pageIndex)) ...<Widget>[
                AppSpacing.hSm,
                Icon(
                  Icons.edit_rounded,
                  size: 13,
                  color: context.colors.primary,
                ),
              ],
            ],
          ),
          IconButton(
            tooltip: 'Next page',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: pageIndex < pageCount - 1
                ? () => onChanged(pageIndex + 1)
                : null,
          ),
        ],
      ),
    );
  }
}
