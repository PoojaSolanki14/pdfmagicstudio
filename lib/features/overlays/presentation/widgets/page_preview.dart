import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/data/page_raster_service.dart';
import '../../../pdf_operations/providers/pdf_operations_providers.dart';

/// A rendered page with something drawn over it, at the page's own proportions.
///
/// The aspect ratio comes from the render rather than from a fixed frame, which
/// is what lets an overlay be positioned against the *page* instead of against
/// a box the page happens to sit in. Every overlay tool then places its marks
/// with the same `OverlayAnchor.place` the engine uses, so what is previewed is
/// what is written — the one thing a preview exists to guarantee.
class PagePreview extends ConsumerStatefulWidget {
  const PagePreview({
    required this.file,
    required this.pageIndex,
    required this.overlayBuilder,
    super.key,
  });

  final File file;
  final int pageIndex;

  /// Builds the mark, given the page's size in logical pixels.
  final Widget Function(BuildContext context, Size page) overlayBuilder;

  @override
  ConsumerState<PagePreview> createState() => _PagePreviewState();
}

class _PagePreviewState extends ConsumerState<PagePreview> {
  RasteredPage? _page;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PagePreview oldWidget) {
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

    if (page == null) {
      return AspectRatio(
        aspectRatio: 0.72,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.rSm,
            color: context.colors.surfaceContainer,
          ),
          child: Center(
            child: _failed
                ? Icon(
                    Icons.broken_image_rounded,
                    color: context.colors.onSurfaceVariant,
                  )
                : const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: page.aspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadii.rSm,
          border: Border.all(color: context.colors.outlineVariant),
        ),
        child: ClipRRect(
          borderRadius: AppRadii.rSm,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Size size = constraints.biggest;
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.memory(
                    page.png,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                  ),
                  IgnorePointer(child: widget.overlayBuilder(context, size)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
