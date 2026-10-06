import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../pdf_operations/domain/page_layout.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/reorderable_page_grid.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import '../domain/scan_session.dart';
import '../providers/scanner_providers.dart';
import 'widgets/scan_page_tile.dart';

/// Capture pages with the camera and turn them into a PDF.
///
/// The capture itself belongs to the platform — Android's ML Kit scanner, iOS's
/// VisionKit — so this screen owns everything *after* the shutter: reviewing,
/// reordering, re-shooting, filtering and naming. That is where the work
/// actually is; a scanner that captures beautifully and then gives you no way
/// to drop the page you fumbled is not much use.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _hasOpenedScanner = false;

  @override
  void initState() {
    super.initState();
    // Open the camera immediately on a fresh session. Someone who taps "Scan
    // Document" wants the camera, not a screen telling them to tap again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(scanControllerProvider).session.isEmpty) {
        unawaited(_capture());
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ScanState scan = ref.watch(scanControllerProvider);

    ref.listen<ScanState>(scanControllerProvider, (
      ScanState? previous,
      ScanState next,
    ) {
      if (next.failure != null && next.failure != previous?.failure) {
        AppFeedback.failure(
          context,
          next.failure!,
          onOpenSettings: () =>
              ref.read(permissionServiceProvider).openSettings(),
        );
      }
    });

    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: 'Save as PDF',
      actionIcon: Icons.picture_as_pdf_rounded,
      onAction: scan.canSave ? () => _save(scan.session) : null,
      summary: _summaryFor(scan),
      secondaryAction: scan.session.isEmpty
          ? null
          : SecondaryButton(
              label: 'Add more pages',
              icon: Icons.add_a_photo_rounded,
              onPressed: _capture,
            ),
      onResultDismissed: () {
        ref.read(scanControllerProvider.notifier).reset();
        _nameController.clear();
      },
      appBarActions: <Widget>[
        if (scan.session.isNotEmpty) ...<Widget>[
          PopupMenuButton<ScanFilter>(
            tooltip: 'Apply a filter to every page',
            icon: const Icon(Icons.auto_fix_high_rounded),
            onSelected: (ScanFilter filter) => ref
                .read(scanControllerProvider.notifier)
                .applyFilterToAll(filter),
            itemBuilder: (BuildContext context) => ScanFilter.values
                .map(
                  (ScanFilter filter) => PopupMenuItem<ScanFilter>(
                    value: filter,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(filter.label),
                      subtitle: Text(filter.description),
                    ),
                  ),
                )
                .toList(),
          ),
          IconButton(
            tooltip: 'Discard this scan',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _discard,
          ),
        ],
      ],
      body: scan.session.isEmpty
          ? _EmptyScan(tool: widget.tool, onCapture: _capture)
          : _buildReview(scan),
    );
  }

  String _summaryFor(ScanState scan) {
    if (scan.session.isEmpty) {
      return _hasOpenedScanner
          ? 'Nothing captured yet — tap to open the camera again'
          : 'Opening the camera';
    }
    if (scan.isRendering) {
      final int count = scan.rendering.length;
      return 'Applying filter to $count '
          '${count == 1 ? 'page' : 'pages'}…';
    }
    final int pages = scan.session.length;
    return '$pages ${pages == 1 ? 'page' : 'pages'} · drag to reorder, '
        'tap a page to change it';
  }

  Widget _buildReview(ScanState scan) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: TextField(
            controller: _nameController,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Document name',
              hintText: scan.session.resolvedName(DateTime.now()),
              prefixIcon: const Icon(Icons.title_rounded),
            ),
            onChanged: ref.read(scanControllerProvider.notifier).setName,
          ),
        ),
        Expanded(
          child: ReorderablePageGrid(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            itemCount: scan.session.length,
            maxTileWidth: context.responsive<double>(compact: 120, medium: 140),
            onReorder: ref.read(scanControllerProvider.notifier).reorder,
            itemBuilder: (BuildContext context, int index) {
              final ScannedPage page = scan.session.pages[index];
              return ScanPageTile(
                key: ValueKey<String>(page.id),
                page: page,
                position: index + 1,
                isRendering: scan.rendering.contains(page.id),
                onTap: () => _showPageActions(index, page),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _capture() async {
    setState(() => _hasOpenedScanner = true);
    await ref.read(scanControllerProvider.notifier).capture();
  }

  Future<void> _showPageActions(int index, ScannedPage page) async {
    final ScanController controller = ref.read(scanControllerProvider.notifier);

    await AppFeedback.sheet<void>(
      context,
      title: 'Page ${index + 1}',
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            RadioGroup<ScanFilter>(
              groupValue: page.filter,
              onChanged: (ScanFilter? picked) {
                Navigator.of(context).pop();
                if (picked != null) {
                  unawaited(controller.applyFilter(index, picked));
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final ScanFilter filter in ScanFilter.values)
                    RadioListTile<ScanFilter>(
                      value: filter,
                      title: Text(filter.label),
                      subtitle: Text(filter.description),
                    ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.rotate_90_degrees_cw_rounded),
              title: const Text('Rotate right'),
              onTap: () {
                Navigator.of(context).pop();
                controller.rotate(index, clockwise: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.rotate_90_degrees_ccw_rounded),
              title: const Text('Rotate left'),
              onTap: () {
                Navigator.of(context).pop();
                controller.rotate(index, clockwise: false);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: context.colors.error,
              ),
              title: Text(
                'Remove this page',
                style: TextStyle(color: context.colors.error),
              ),
              onTap: () {
                Navigator.of(context).pop();
                controller.removeAt(index);
              },
            ),
            AppSpacing.vLg,
          ],
        ),
      ),
    );
  }

  Future<void> _discard() async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Discard this scan?',
      message: 'All captured pages will be deleted. This cannot be undone.',
      confirmLabel: 'Discard',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    await ref.read(scanControllerProvider.notifier).discard();
    if (mounted) _nameController.clear();
  }

  Future<void> _save(ScanSession session) async {
    final List<String> paths = session.outputPaths;
    final String name = session.resolvedName(DateTime.now());

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .imagesToPdf(
                paths,
                outputName: name,
                // A scan's page *is* the document; forcing it onto A4 would
                // letterbox a receipt and crop a landscape page.
                layout: PageLayout.scan,
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// Shown before the first capture, and again if the user backs out of the
/// scanner without keeping anything.
class _EmptyScan extends StatelessWidget {
  const _EmptyScan({required this.tool, required this.onCapture});

  final PdfTool tool;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => EmptyStateView(
    icon: Icons.document_scanner_rounded,
    title: 'Ready to scan',
    message:
        'Point the camera at a page. Edges are found automatically, and you '
        'can capture as many pages as you need before saving.',
    accent: tool.accent,
    actionLabel: 'Open the camera',
    onAction: onCapture,
  );
}
