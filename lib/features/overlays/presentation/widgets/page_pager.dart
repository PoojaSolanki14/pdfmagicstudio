import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';

/// Steps a preview through the document without leaving the tool.
///
/// Every overlay tool needs it, for the same reason: an overlay that looks
/// right on page one can collide with a figure on page four, and the only way
/// to know is to look.
class PagePager extends StatelessWidget {
  const PagePager({
    required this.index,
    required this.pageCount,
    required this.onChanged,
    super.key,
  });

  final int index;
  final int pageCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        IconButton(
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: index > 0 ? () => onChanged(index - 1) : null,
        ),
        Text(
          'Previewing page ${index + 1} of $pageCount',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        IconButton(
          tooltip: 'Next page',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: index < pageCount - 1 ? () => onChanged(index + 1) : null,
        ),
      ],
    );
  }
}
