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

/// Removes the selected pages.
///
/// The selection here is what *goes*, so the grid does not dim the unselected
/// pages — the survivors are the majority and fading them would invert the
/// visual weight of the operation.
class DeletePagesScreen extends ConsumerStatefulWidget {
  const DeletePagesScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<DeletePagesScreen> createState() => _DeletePagesScreenState();
}

class _DeletePagesScreenState extends ConsumerState<DeletePagesScreen>
    with SingleSourceToolState<DeletePagesScreen> {
  PageSelection _selection = PageSelection.empty;

  @override
  void onSourceChanged(SourceDocument? source) =>
      setState(() => _selection = PageSelection.empty);

  /// Deleting everything is the one selection that cannot be honoured: a PDF
  /// with no pages is not a document.
  bool get _wouldEmptyDocument =>
      _selection.isNotEmpty && _selection.length >= pageCount;

  bool get _canDelete => _selection.isNotEmpty && !_wouldEmptyDocument;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Delete pages',
      actionIcon: Icons.delete_sweep_rounded,
      onAction: _canDelete ? _delete : null,
      summary: _summary,
      onResultDismissed: () => setState(() => _selection = PageSelection.empty),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : PageSelectionGrid(
              file: doc.file,
              pageCount: doc.pageCount,
              selection: _selection,
              onChanged: (PageSelection next) =>
                  setState(() => _selection = next),
              header: ToolSourceHeader(source: doc, onChange: chooseSource),
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF and pick the pages to remove';
    if (_selection.isEmpty) return 'Select the pages you want to remove';
    if (_wouldEmptyDocument) return 'At least one page has to stay';
    final int remaining = pageCount - _selection.length;
    return 'Removing ${_selection.length} of $pageCount · '
        '$remaining ${remaining == 1 ? 'page' : 'pages'} left';
  }

  Future<void> _delete() async {
    final SourceDocument doc = source!;
    final PageSelection selection = _selection;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .deletePages(doc, selection, onProgress: onProgress),
        );
  }
}
