import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/page_raster_service.dart';
import '../../domain/page_plan.dart';
import '../../providers/pdf_operations_providers.dart';

/// One page of a document, rendered, numbered and selectable.
///
/// Renders through [PageRasterService], which coalesces the burst of requests a
/// grid produces while scrolling into a single platform call. The tile keeps a
/// fixed aspect while it waits so the grid does not reflow when images land —
/// a page grid that shuffles itself under the user's thumb is unusable.
class PageTile extends ConsumerStatefulWidget {
  const PageTile({
    required this.file,
    required this.sourceIndex,
    required this.displayNumber,
    super.key,
    this.turn = PageTurn.none,
    this.isSelected = false,
    this.showSelection = false,
    this.selectionOrder,
    this.onTap,
    this.onLongPress,
    this.overlay,
    this.isDimmed = false,
  });

  final File file;

  /// Zero-based index into the source document — what gets rendered.
  final int sourceIndex;

  /// The number shown on the tile. Differs from [sourceIndex] once pages have
  /// been reordered: the badge tells the user where the page *is*, not where it
  /// came from.
  final int displayNumber;

  /// Extra rotation applied on top of what the rendered image already carries.
  final PageTurn turn;

  final bool isSelected;
  final bool showSelection;

  /// One-based position when order matters, shown instead of a tick.
  final int? selectionOrder;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Per-tile controls, such as the rotate buttons in the organise grid.
  final Widget? overlay;

  /// Greys the tile out — used for pages a plan is about to drop.
  final bool isDimmed;

  @override
  ConsumerState<PageTile> createState() => _PageTileState();
}

class _PageTileState extends ConsumerState<PageTile> {
  RasteredPage? _rendered;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceIndex != widget.sourceIndex ||
        oldWidget.file.path != widget.file.path) {
      _rendered = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    final PageRasterService raster = ref.read(pageRasterServiceProvider);

    // Already in memory: paint it this frame rather than after a rebuild, so
    // scrolling back over rendered pages shows no placeholder at all.
    final RasteredPage? cached = raster.peek(widget.file, widget.sourceIndex);
    if (cached != null) {
      _rendered = cached;
      return;
    }

    final RasteredPage? result = await raster.page(
      widget.file,
      widget.sourceIndex,
    );
    if (!mounted) return;
    setState(() {
      _rendered = result;
      _failed = result == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool selected = widget.isSelected || widget.selectionOrder != null;

    return Semantics(
      label: 'Page ${widget.displayNumber}',
      selected: selected,
      button: widget.onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          borderRadius: AppRadii.rSm,
          child: Opacity(
            opacity: widget.isDimmed ? 0.35 : 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _Sheet(
                        selected: selected,
                        child: RotatedBox(
                          quarterTurns: widget.turn.quarterTurns,
                          child: _preview(context),
                        ),
                      ),
                      if (widget.showSelection)
                        Positioned(
                          top: AppSpacing.xs,
                          left: AppSpacing.xs,
                          child: _SelectionBadge(
                            order: widget.selectionOrder,
                            isSelected: selected,
                          ),
                        ),
                      if (widget.overlay != null)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: widget.overlay!,
                        ),
                    ],
                  ),
                ),
                AppSpacing.vXs,
                Text(
                  '${widget.displayNumber}',
                  style: context.texts.labelSmall?.copyWith(
                    color: selected
                        ? context.colors.primary
                        : context.colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final RasteredPage? page = _rendered;
    if (page != null) {
      return Image.memory(
        Uint8List.fromList(page.png),
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
    }
    if (_failed) {
      return Center(
        child: Icon(
          Icons.broken_image_outlined,
          size: 20,
          color: context.colors.onSurfaceVariant,
        ),
      );
    }
    return const _RenderingPlaceholder();
  }
}

/// The paper the page sits on: a white sheet with a border that thickens and
/// tints when selected, which reads at a glance across a dense grid.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.rXs,
        color: context.isDark
            ? context.colors.surfaceContainerHigh
            : Colors.white,
        border: Border.all(
          color: selected
              ? context.colors.primary
              : context.colors.outlineVariant,
          width: selected ? 2.5 : 1,
        ),
      ),
      child: ClipRRect(borderRadius: AppRadii.rXs, child: child),
    );
  }
}

class _SelectionBadge extends StatelessWidget {
  const _SelectionBadge({required this.order, required this.isSelected});

  final int? order;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    if (!isSelected) {
      return Icon(
        Icons.radio_button_unchecked_rounded,
        size: 20,
        color: context.colors.outline,
      );
    }
    return CircleAvatar(
      radius: 11,
      backgroundColor: context.colors.primary,
      child: order == null
          ? Icon(Icons.check_rounded, size: 14, color: context.colors.onPrimary)
          : Text(
              '$order',
              style: context.texts.labelSmall?.copyWith(
                color: context.colors.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}

class _RenderingPlaceholder extends StatelessWidget {
  const _RenderingPlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surfaceContainer,
    child: Center(
      child: SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: context.colors.outline,
        ),
      ),
    ),
  );
}
