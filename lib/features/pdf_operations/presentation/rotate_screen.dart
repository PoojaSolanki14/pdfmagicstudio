import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/page_plan.dart';
import '../domain/page_selection.dart';
import '../domain/pdf_operation.dart';
import '../domain/pdf_operations_repository.dart';
import '../providers/pdf_operations_providers.dart';
import 'widgets/page_selection_grid.dart';
import 'widgets/single_source_tool.dart';
import 'widgets/tool_scaffold.dart';

/// Turns pages by a quarter, a half or three quarters.
///
/// The grid previews the rotation live on the selected tiles, which is the
/// whole reason to render pages here at all: "90° left" and "90° right" are
/// indistinguishable as words to someone holding a scanned page that is
/// upside-down, and obvious as pictures.
///
/// An empty selection means every page — stated in the summary rather than
/// silently, because "rotate" with nothing selected doing nothing is the more
/// common design and the less useful one.
class RotateScreen extends ConsumerStatefulWidget {
  const RotateScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<RotateScreen> createState() => _RotateScreenState();
}

class _RotateScreenState extends ConsumerState<RotateScreen>
    with SingleSourceToolState<RotateScreen> {
  PageSelection _selection = PageSelection.empty;
  PageTurn _turn = PageTurn.quarter;

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _selection = PageSelection.empty;
    _turn = PageTurn.quarter;
  });

  /// Pages the rotation will actually touch.
  PageSelection get _targets =>
      _selection.isEmpty ? PageSelection.everyPageOf(pageCount) : _selection;

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Rotate and save',
      actionIcon: Icons.rotate_90_degrees_cw_rounded,
      onAction: hasSource ? _rotate : null,
      summary: _summary,
      onResultDismissed: () => setState(() => _selection = PageSelection.empty),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              children: <Widget>[
                Expanded(
                  child: PageSelectionGrid(
                    file: doc.file,
                    pageCount: doc.pageCount,
                    selection: _selection,
                    turnOf: (int index) =>
                        _targets.containsIndex(index) ? _turn : PageTurn.none,
                    onChanged: (PageSelection next) =>
                        setState(() => _selection = next),
                    header: ToolSourceHeader(
                      source: doc,
                      onChange: chooseSource,
                    ),
                  ),
                ),
                _TurnPicker(
                  turn: _turn,
                  onChanged: (PageTurn next) {
                    ref.read(hapticServiceProvider).selection();
                    setState(() => _turn = next);
                  },
                ),
              ],
            ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to rotate';
    final int count = _targets.length;
    final String scope = _selection.isEmpty
        ? 'all $count ${count == 1 ? 'page' : 'pages'}'
        : '$count of $pageCount pages';
    return '${_turn.label} · $scope';
  }

  Future<void> _rotate() async {
    final SourceDocument doc = source!;
    final PageSelection selection = _selection;
    final PageTurn turn = _turn;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .rotatePages(doc, selection, turn, onProgress: onProgress),
        );
  }
}

/// The three rotations, as pictures rather than degrees.
class _TurnPicker extends StatelessWidget {
  const _TurnPicker({required this.turn, required this.onChanged});

  final PageTurn turn;
  final ValueChanged<PageTurn> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: SegmentedButton<PageTurn>(
        segments: const <ButtonSegment<PageTurn>>[
          ButtonSegment<PageTurn>(
            value: PageTurn.threeQuarter,
            icon: Icon(Icons.rotate_90_degrees_ccw_rounded),
            label: Text('Left'),
          ),
          ButtonSegment<PageTurn>(
            value: PageTurn.quarter,
            icon: Icon(Icons.rotate_90_degrees_cw_rounded),
            label: Text('Right'),
          ),
          ButtonSegment<PageTurn>(
            value: PageTurn.half,
            icon: Icon(Icons.flip_camera_android_rounded),
            label: Text('180°'),
          ),
        ],
        selected: <PageTurn>{turn},
        showSelectedIcon: false,
        onSelectionChanged: (Set<PageTurn> picked) => onChanged(picked.first),
        style: SegmentedButton.styleFrom(textStyle: context.texts.labelLarge),
      ),
    );
  }
}
