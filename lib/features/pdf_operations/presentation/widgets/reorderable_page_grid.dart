import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';

/// A grid whose items can be dragged into any position.
///
/// Flutter ships `ReorderableListView`, which is one-dimensional, and
/// `GridView`, which cannot reorder. Laying a grid out inside a reorderable
/// list would only let whole rows move, which is not what anyone means by
/// rearranging pages — so this uses `LongPressDraggable` over a plain
/// `GridView` and moves one item at a time.
///
/// Long-press to start rather than press-and-drag, because the grid scrolls
/// vertically and an immediate drag would steal every scroll gesture.
class ReorderablePageGrid extends StatefulWidget {
  const ReorderablePageGrid({
    required this.itemCount,
    required this.itemBuilder,
    required this.onReorder,
    super.key,
    this.maxTileWidth = 120,
    this.padding = EdgeInsets.zero,
    this.spacing = AppSpacing.md,
    this.aspectRatio = 0.66,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// Moves the item at [from] so that it occupies index [to].
  final void Function(int from, int to) onReorder;

  final double maxTileWidth;
  final EdgeInsets padding;
  final double spacing;
  final double aspectRatio;

  @override
  State<ReorderablePageGrid> createState() => _ReorderablePageGridState();
}

class _ReorderablePageGridState extends State<ReorderablePageGrid> {
  final ScrollController _scrollController = ScrollController();

  int? _dragging;
  int? _hovering;
  Timer? _autoScroll;

  /// How close to an edge a drag must be, in logical pixels, before the grid
  /// scrolls itself. Roughly a tile's height, so the pointer does not have to
  /// leave the content to reach it.
  static const double _autoScrollMargin = 96;
  static const double _autoScrollStep = 14;

  @override
  void dispose() {
    _autoScroll?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available =
            constraints.maxWidth - widget.padding.horizontal;
        final int columns = (available / widget.maxTileWidth).floor().clamp(
          2,
          8,
        );

        return GridView.builder(
          controller: _scrollController,
          padding: widget.padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: widget.aspectRatio,
            crossAxisSpacing: widget.spacing,
            mainAxisSpacing: widget.spacing,
          ),
          itemCount: widget.itemCount,
          itemBuilder: _buildCell,
        );
      },
    );
  }

  Widget _buildCell(BuildContext context, int index) {
    final Widget child = widget.itemBuilder(context, index);
    final bool isSource = _dragging == index;
    final bool isTarget = _hovering == index && _dragging != index;

    return DragTarget<int>(
      onWillAcceptWithDetails: (DragTargetDetails<int> details) {
        if (details.data == index) return false;
        if (_hovering != index) {
          // Deferred: a DragTarget may report a hover during the drag's own
          // build, and setting state synchronously there is a framework error.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _hovering = index);
          });
        }
        return true;
      },
      onLeave: (int? _) {
        if (_hovering == index) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _hovering == index) setState(() => _hovering = null);
          });
        }
      },
      onAcceptWithDetails: (DragTargetDetails<int> details) {
        _stopAutoScroll();
        setState(() {
          _hovering = null;
          _dragging = null;
        });
        widget.onReorder(details.data, index);
      },
      builder: (BuildContext context, List<int?> _, List<dynamic> _) {
        return AnimatedContainer(
          duration: AppMotion.instant,
          decoration: BoxDecoration(
            borderRadius: AppRadii.rSm,
            color: isTarget
                ? context.colors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
          ),
          child: LongPressDraggable<int>(
            data: index,
            maxSimultaneousDrags: 1,
            onDragStarted: () => setState(() => _dragging = index),
            onDragUpdate: _onDragUpdate,
            onDragEnd: (DraggableDetails _) => _endDrag(),
            onDraggableCanceled: (Velocity _, Offset _) => _endDrag(),
            feedback: _DragFeedback(child: child),
            childWhenDragging: Opacity(opacity: 0.25, child: child),
            child: Opacity(opacity: isSource ? 0.25 : 1, child: child),
          ),
        );
      },
    );
  }

  void _endDrag() {
    _stopAutoScroll();
    if (!mounted) return;
    setState(() {
      _dragging = null;
      _hovering = null;
    });
  }

  /// Scrolls the grid when a drag reaches the top or bottom edge, so pages can
  /// be moved further than one screenful without dropping and re-grabbing.
  void _onDragUpdate(DragUpdateDetails details) {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    if (box == null) return;

    final double localY = box.globalToLocal(details.globalPosition).dy;
    final double height = box.size.height;

    if (localY < _autoScrollMargin) {
      _startAutoScroll(-_autoScrollStep);
    } else if (localY > height - _autoScrollMargin) {
      _startAutoScroll(_autoScrollStep);
    } else {
      _stopAutoScroll();
    }
  }

  void _startAutoScroll(double delta) {
    if (_autoScroll != null) return;
    _autoScroll = Timer.periodic(const Duration(milliseconds: 16), (Timer _) {
      if (!_scrollController.hasClients) return;
      final ScrollPosition position = _scrollController.position;
      final double next = (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (next == position.pixels) {
        _stopAutoScroll();
        return;
      }
      _scrollController.jumpTo(next);
    });
  }

  void _stopAutoScroll() {
    _autoScroll?.cancel();
    _autoScroll = null;
  }
}

/// The tile that follows the finger: lifted, slightly enlarged, and detached
/// from the grid's own material so it reads as picked up.
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 1.08,
      child: Material(
        color: Colors.transparent,
        elevation: 8,
        borderRadius: AppRadii.rSm,
        shadowColor: context.colors.shadow,
        child: SizedBox(width: 120, height: 182, child: child),
      ),
    );
  }
}
