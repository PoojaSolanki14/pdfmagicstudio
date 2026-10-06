import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../domain/page_selection.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/page_selection_grid.dart';
import 'widgets/single_source_tool.dart';
import 'widgets/tool_scaffold.dart';

/// Saves the selected pages as a new document, leaving the original alone.
///
/// The mirror image of delete, and worth being a separate tool rather than a
/// checkbox on one: "keep these three pages" and "drop these three pages" are
/// different intentions, and a user who picks the wrong one finds out only
/// after the operation has run.
class ExtractPagesScreen extends ConsumerStatefulWidget {
  const ExtractPagesScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<ExtractPagesScreen> createState() => _ExtractPagesScreenState();
}

class _ExtractPagesScreenState extends ConsumerState<ExtractPagesScreen>
    with SingleSourceToolState<ExtractPagesScreen> {
  PageSelection _selection = PageSelection.empty;

  @override
  void onSourceChanged(SourceDocument? source) =>
      setState(() => _selection = PageSelection.empty);

  bool get _canExtract => _selection.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Extract pages',
      actionIcon: Icons.content_cut_rounded,
      onAction: _canExtract ? _extract : null,
      summary: _summary,
      onResultDismissed: () => setState(() => _selection = PageSelection.empty),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : PageSelectionGrid(
              file: doc.file,
              pageCount: doc.pageCount,
              selection: _selection,
              // Here the selection is what survives, so everything else fades.
              dimUnselected: true,
              onChanged: (PageSelection next) =>
                  setState(() => _selection = next),
              header: ToolSourceHeader(source: doc, onChange: chooseSource),
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF and pick the pages to keep';
    if (_selection.isEmpty) return 'Select the pages you want to save';
    if (_selection.length == pageCount) {
      return 'That is the whole document — deselect what you do not need';
    }
    return 'Saving ${_selection.length} of $pageCount pages · '
        '${_selection.toExpression()}';
  }

  Future<void> _extract() async {
    final SourceDocument doc = source!;
    final PageSelection selection = _selection;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .extractPages(doc, selection, onProgress: onProgress),
        );
  }
}
