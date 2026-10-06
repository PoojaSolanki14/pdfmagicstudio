import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/data/page_raster_service.dart';
import '../../../pdf_operations/domain/redaction.dart';
import '../../../pdf_operations/providers/pdf_operations_providers.dart';

/// Draws boxes over a rendered page and reports them in page coordinates.
///
/// The page is laid out at its *own* aspect ratio rather than inside a fixed
/// frame. That is the difference between this and the crop canvas, and it is
/// not cosmetic: a crop rectangle that is a few percent out trims a slightly
/// different margin, whereas a redaction box a few percent out leaves a strip
/// of the thing it was meant to remove. The rectangles are normalised against
/// the image, and the image is exactly what the engine will black out.
class RedactionCanvas extends ConsumerStatefulWidget {
  const RedactionCanvas({
    required this.file,
    required this.pageIndex,
    required this.areas,
    required this.onAdded,
    required this.onRemoved,
    super.key,
  });

  final File file;
  final int pageIndex;

  /// Areas already marked on this page.
  final List<RedactionArea> areas;

  /// Fires with a normalised rectangle when a drag finishes.
  final ValueChanged<Rect> onAdded;

  final ValueChanged<String> onRemoved;

  @override
  ConsumerState<RedactionCanvas> createState() => _RedactionCanvasState();
}

class _RedactionCanvasState extends ConsumerState<RedactionCanvas> {
  RasteredPage? _page;
  bool _failed = false;

  /// The rectangle being dragged, in canvas pixels. Kept separate from the
  /// committed areas so an abandoned drag leaves nothing behind.
  Offset? _dragStart;
  Offset? _dragEnd;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(RedactionCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageIndex != widget.pageIndex ||
        oldWidget.file.path != widget.file.path) {
      _page = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final RasteredPage? rendered = await ref
        .read(pagePreviewRasterProvider)
        .page(widget.file, widget.pageIndex);
    if (!mounted) return;
    setState(() {
      _page = rendered;
      _failed = rendered == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final RasteredPage? page = _page;

    if (_failed) {
      return AspectRatio(
        aspectRatio: 0.72,
        child: _Placeholder(
          child: Icon(
            Icons.broken_image_rounded,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      );
    }

    if (page == null) {
      return const AspectRatio(
        aspectRatio: 0.72,
        child: _Placeholder(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: page.aspectRatio,
      child: ClipRRect(
        borderRadius: AppRadii.rSm,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = constraints.biggest;

            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(color: context.colors.surface),
                  child: Image.memory(
                    page.png,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                  ),
                ),

                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (DragStartDetails d) =>
                      setState(() => _dragStart = _dragEnd = d.localPosition),
                  onPanUpdate: (DragUpdateDetails d) => setState(
                    () => _dragEnd = Offset(
                      d.localPosition.dx.clamp(0.0, size.width),
                      d.localPosition.dy.clamp(0.0, size.height),
                    ),
                  ),
                  onPanEnd: (_) => _commit(size),
                  onPanCancel: () =>
                      setState(() => _dragStart = _dragEnd = null),
                  child: CustomPaint(
                    painter: _RedactionPainter(
                      areas: widget.areas
                          .map((RedactionArea a) => a.bounds)
                          .toList(growable: false),
                      pending: _pendingRect,
                      accent: context.colors.error,
                    ),
                  ),
                ),

                // One delete affordance per box, at its corner. A long press
                // would be less discoverable and a swipe would fight the drag
                // that creates boxes.
                for (final RedactionArea area in widget.areas)
                  Positioned(
                    left: area.bounds.right * size.width - 14,
                    top: area.bounds.top * size.height - 14,
                    child: _RemoveButton(
                      onPressed: () => widget.onRemoved(area.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Rect? get _pendingRect {
    final Offset? start = _dragStart;
    final Offset? end = _dragEnd;
    if (start == null || end == null) return null;
    return Rect.fromPoints(start, end);
  }

  void _commit(Size size) {
    final Rect? pixels = _pendingRect;
    setState(() => _dragStart = _dragEnd = null);
    if (pixels == null || size.isEmpty) return;

    final Rect normalised = Rect.fromLTRB(
      (pixels.left / size.width).clamp(0.0, 1.0),
      (pixels.top / size.height).clamp(0.0, 1.0),
      (pixels.right / size.width).clamp(0.0, 1.0),
      (pixels.bottom / size.height).clamp(0.0, 1.0),
    );

    // A tap is not a box. Anything this small is a mis-touch, and honouring it
    // would flatten a page to remove nothing.
    if (normalised.width < 0.005 || normalised.height < 0.005) return;
    widget.onAdded(normalised);
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remove this area',
      child: InkResponse(
        onTap: onPressed,
        radius: 20,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.surface,
            border: Border.all(color: context.colors.error, width: 1.5),
          ),
          child: Icon(
            Icons.close_rounded,
            size: 16,
            color: context.colors.error,
          ),
        ),
      ),
    );
  }
}

/// Paints the committed areas solid and the one being dragged as an outline.
///
/// Solid, because that is what the page will look like afterwards — a
/// translucent preview would understate a permanent operation.
class _RedactionPainter extends CustomPainter {
  const _RedactionPainter({
    required this.areas,
    required this.pending,
    required this.accent,
  });

  final List<Rect> areas;
  final Rect? pending;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fill = Paint()..color = const Color(0xFF000000);
    for (final Rect area in areas) {
      canvas.drawRect(
        Rect.fromLTRB(
          area.left * size.width,
          area.top * size.height,
          area.right * size.width,
          area.bottom * size.height,
        ),
        fill,
      );
    }

    final Rect? live = pending;
    if (live == null) return;

    canvas
      ..drawRect(live, Paint()..color = accent.withValues(alpha: 0.30))
      ..drawRect(
        live,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent,
      );
  }

  @override
  bool shouldRepaint(_RedactionPainter oldDelegate) =>
      oldDelegate.pending != pending ||
      oldDelegate.accent != accent ||
      !identical(oldDelegate.areas, areas);
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: AppRadii.rSm,
      color: context.colors.surfaceContainer,
    ),
    child: Center(child: child),
  );
}
