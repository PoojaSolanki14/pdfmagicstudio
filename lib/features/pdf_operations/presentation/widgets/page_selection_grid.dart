import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/page_plan.dart';
import '../../domain/page_selection.dart';
import 'page_range_field.dart';
import 'page_tile.dart';

/// Pick pages, either by tapping them or by typing a range.
///
/// Both, in fact — and that is the point. Tapping is right for "these four
/// scans"; typing is right for "1-3, 40-52" in a 90-page document where
/// scrolling to page 52 is the slow part. The two edit the same
/// [PageSelection], so a user can type a range and then tap one page off it.
///
/// The grid is virtualised, so a 500-page document costs nothing until the
/// tiles are scrolled into view; rendering is handled by [PageTile].
class PageSelectionGrid extends StatefulWidget {
  const PageSelectionGrid({
    required this.file,
    required this.pageCount,
    required this.selection,
    required this.onChanged,
    super.key,
    this.header,
    this.turnOf,
    this.dimUnselected = false,
    this.emptyHint,
  });

  final File file;
  final int pageCount;
  final PageSelection selection;
  final ValueChanged<PageSelection> onChanged;

  /// Rendered above the toolbar — normally the tool's source header.
  final Widget? header;

  /// Preview rotation per page, for the rotate tool's live preview.
  final PageTurn Function(int pageIndex)? turnOf;

  /// Fades pages that are *not* selected. Used by extract, where the selection
  /// is what survives; delete leaves it off, because there the selection is
  /// what goes.
  final bool dimUnselected;

  final String? emptyHint;

  @override
  State<PageSelectionGrid> createState() => _PageSelectionGridState();
}

class _PageSelectionGridState extends State<PageSelectionGrid> {
  bool _typing = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: widget.header,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: _Toolbar(
            pageCount: widget.pageCount,
            selection: widget.selection,
            isTyping: _typing,
            onToggleTyping: () => setState(() => _typing = !_typing),
            onSelectAll: () =>
                widget.onChanged(PageSelection.everyPageOf(widget.pageCount)),
            onSelectNone: () => widget.onChanged(PageSelection.empty),
            onInvert: () => widget.onChanged(
              widget.selection.complementWithin(widget.pageCount),
            ),
          ),
        ),
        if (_typing)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: PageRangeField(
              // Rebuilds the field when the document changes so it does not
              // keep validating against the previous page count.
              key: ValueKey<String>('${widget.file.path}#${widget.pageCount}'),
              pageCount: widget.pageCount,
              initialExpression: widget.selection.toExpression(),
              autofocus: true,
              onChanged: (PageSelection? parsed) =>
                  widget.onChanged(parsed ?? PageSelection.empty),
            ),
          ),
        AppSpacing.vMd,
        Expanded(child: _buildGrid(context)),
      ],
    );
  }

  Widget _buildGrid(BuildContext context) {
    if (widget.pageCount == 0) {
      return Center(
        child: Text(
          widget.emptyHint ?? 'This document has no pages.',
          style: context.texts.bodyMedium,
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        // A tile wide enough to read a page number on and see the shape of the
        // page; more columns than this and the previews stop being useful.
        maxCrossAxisExtent: context.responsive<double>(
          compact: 120,
          medium: 140,
        ),
        childAspectRatio: 0.66,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
      ),
      itemCount: widget.pageCount,
      itemBuilder: (BuildContext context, int index) {
        final bool selected = widget.selection.containsIndex(index);
        return PageTile(
          file: widget.file,
          sourceIndex: index,
          displayNumber: index + 1,
          turn: widget.turnOf?.call(index) ?? PageTurn.none,
          isSelected: selected,
          showSelection: true,
          isDimmed: widget.dimUnselected && !selected,
          onTap: () => widget.onChanged(widget.selection.togglePage(index + 1)),
        );
      },
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.pageCount,
    required this.selection,
    required this.isTyping,
    required this.onToggleTyping,
    required this.onSelectAll,
    required this.onSelectNone,
    required this.onInvert,
  });

  final int pageCount;
  final PageSelection selection;
  final bool isTyping;
  final VoidCallback onToggleTyping;
  final VoidCallback onSelectAll;
  final VoidCallback onSelectNone;
  final VoidCallback onInvert;

  @override
  Widget build(BuildContext context) {
    final bool all = selection.length == pageCount && pageCount > 0;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            selection.isEmpty ? 'Tap pages to select' : selection.describe(),
            style: context.texts.bodySmall?.copyWith(
              color: selection.isEmpty
                  ? context.colors.onSurfaceVariant
                  : context.colors.primary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: 'Invert selection',
          icon: const Icon(Icons.flip_to_back_rounded),
          visualDensity: VisualDensity.compact,
          onPressed: selection.isEmpty ? null : onInvert,
        ),
        IconButton(
          tooltip: isTyping ? 'Hide page range' : 'Type a page range',
          icon: Icon(
            isTyping ? Icons.keyboard_hide_rounded : Icons.keyboard_rounded,
          ),
          visualDensity: VisualDensity.compact,
          isSelected: isTyping,
          onPressed: onToggleTyping,
        ),
        TextButton(
          onPressed: all ? onSelectNone : onSelectAll,
          child: Text(all ? 'Clear' : 'All'),
        ),
      ],
    );
  }
}
