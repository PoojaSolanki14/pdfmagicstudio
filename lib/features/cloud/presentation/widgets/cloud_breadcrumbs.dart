import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/cloud_entry.dart';

/// The path bar above a remote folder listing.
///
/// Horizontal and scrolled to the end, because a nested path is wider than a
/// phone and the segment that matters is the one the user is standing in. A
/// truncating single line would put the useful half off-screen; a wrapping one
/// would change the height of the list header as the user navigates.
class CloudBreadcrumbs extends StatefulWidget {
  const CloudBreadcrumbs({required this.path, required this.onTap, super.key});

  final List<CloudCrumb> path;

  /// Receives the index within [path].
  final ValueChanged<int> onTap;

  @override
  State<CloudBreadcrumbs> createState() => _CloudBreadcrumbsState();
}

class _CloudBreadcrumbsState extends State<CloudBreadcrumbs> {
  final ScrollController _controller = ScrollController();

  @override
  void didUpdateWidget(CloudBreadcrumbs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path.length > oldWidget.path.length) _scrollToEnd();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Deferred a frame: the new segment has not been laid out yet when this
  /// runs, so `maxScrollExtent` is still the old one.
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.animateTo(
        _controller.position.maxScrollExtent,
        duration: AppMotion.fast,
        curve: AppMotion.emphasised,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: widget.path.length,
        itemBuilder: (BuildContext context, int index) {
          final bool isLast = index == widget.path.length - 1;
          return Row(
            children: <Widget>[
              if (index > 0)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: context.colors.onSurfaceVariant,
                ),
              TextButton(
                // The folder already on screen is not a destination.
                onPressed: isLast ? null : () => widget.onTap(index),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  foregroundColor: context.colors.primary,
                  disabledForegroundColor: context.colors.onSurface,
                ),
                child: Text(
                  widget.path[index].name,
                  style: isLast
                      ? context.texts.titleSmall
                      : context.texts.bodyMedium,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
