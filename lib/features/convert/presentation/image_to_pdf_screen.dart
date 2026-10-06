import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/extensions/formatting_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../files/data/file_import_service.dart';
import '../../files/providers/library_providers.dart';
import '../../pdf_operations/domain/page_layout.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/choice_cards.dart';
import 'widgets/page_layout_editor.dart';

/// Assembles pictures into a document.
///
/// The operation itself is [PdfOperationsRepository.imagesToPdf], which the
/// scanner has used since Phase 4. This screen is a second *caller* of it, not a
/// second implementation — one PDF-from-images writer means the scanner and this
/// tool cannot drift apart on how a page gets sized.
///
/// What the screen owns is the two things a scan does not have to ask about.
/// **Order**, because a scanner produces pages in the order they were captured
/// and a file picker produces them in whatever order the system feels like, which
/// is very often alphabetical over names like `IMG_9.jpg` and `IMG_10.jpg`. So the
/// list is reorderable and shows its numbering. And **paper**, because a scan's
/// page is the document while a folder of photographs may well be destined for
/// A4.
class ImageToPdfScreen extends ConsumerStatefulWidget {
  const ImageToPdfScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<ImageToPdfScreen> createState() => _ImageToPdfScreenState();
}

class _ImageToPdfScreenState extends ConsumerState<ImageToPdfScreen> {
  final List<File> _images = <File>[];
  final TextEditingController _nameController = TextEditingController();

  /// Photographs default to A4 with a margin rather than to the scanner's
  /// fit-to-image. A captured page *is* a document; a camera roll picture is
  /// content that usually wants putting on paper.
  PageLayout _layout = PageLayout.document;

  bool _isPicking = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolScaffold(
      tool: widget.tool,
      scrollable: false,
      actionLabel: _images.length <= 1
          ? 'Make a PDF'
          : 'Make a PDF of ${_images.length} pages',
      actionIcon: Icons.picture_as_pdf_rounded,
      onAction: _images.isEmpty ? null : _convert,
      summary: _summary,
      secondaryAction: _images.isEmpty
          ? null
          : SecondaryButton(
              label: 'Add more images',
              icon: Icons.add_photo_alternate_rounded,
              isLoading: _isPicking,
              onPressed: _pick,
            ),
      onResultDismissed: () => setState(() {
        _images.clear();
        _nameController.clear();
      }),
      body: _images.isEmpty
          ? EmptyStateView(
              icon: widget.tool.icon,
              title: widget.tool.label,
              message:
                  'Choose photos or scans and they become the pages of one '
                  'document, in the order you arrange them.',
              accent: widget.tool.accent,
              actionLabel: 'Choose images',
              onAction: _pick,
            )
          : _buildBody(),
    );
  }

  Widget _buildBody() {
    // A `ReorderableListView` must own its scrolling, so the whole body scrolls
    // here rather than being wrapped by ToolScaffold — hence `scrollable: false`
    // above. The settings ride along as header and footer slivers of the same
    // list, which is what keeps drag-to-reorder working while the user can still
    // reach the paper controls.
    return ReorderableListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Document name',
              hintText: 'Leave blank to name it after the first image',
              prefixIcon: Icon(Icons.title_rounded),
            ),
          ),
          AppSpacing.vXl,
          Text('Pages, in order', style: context.texts.titleSmall),
          AppSpacing.vXxs,
          Text(
            'Drag to rearrange. A picker often hands files back alphabetically, '
            'which puts image 10 before image 9.',
            style: context.texts.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          AppSpacing.vSm,
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PageLayoutEditor(
              layout: _layout,
              onChanged: (PageLayout next) => setState(() => _layout = next),
            ),
            AppSpacing.vXl,
            const ToolNotice(
              icon: Icons.high_quality_rounded,
              message:
                  'JPEGs are embedded exactly as they are, so nothing is '
                  're-compressed and no quality is lost on the way in. An '
                  'image that will not open is left out rather than failing the '
                  'whole document.',
            ),
          ],
        ),
      ),
      onReorderItem: _reorder,
      children: <Widget>[
        for (int i = 0; i < _images.length; i++)
          _ImageRow(
            key: ValueKey<String>(_images[i].path),
            file: _images[i],
            position: i + 1,
            onRemove: () => setState(() => _images.removeAt(i)),
          ),
      ],
    );
  }

  /// `onReorderItem` rather than the deprecated `onReorder`: this one hands back
  /// a destination index already adjusted for the removal, so there is no
  /// off-by-one to get wrong when the drag went downwards.
  void _reorder(int oldIndex, int newIndex) {
    setState(() => _images.insert(newIndex, _images.removeAt(oldIndex)));
  }

  String get _summary {
    if (_images.isEmpty) return 'Choose the images to bind together';

    final int bytes = _images.fold<int>(
      0,
      (int sum, File f) => sum + (f.existsSync() ? f.lengthSync() : 0),
    );
    final String paper = _layout.sizing == PageSizing.fitToImage
        ? 'pages matching each image'
        : '${_layout.sizing.label} pages';

    return '${_images.length} ${_images.length == 1 ? 'image' : 'images'} · '
        '${bytes.asFileSize} · $paper';
  }

  Future<void> _pick() async {
    setState(() => _isPicking = true);

    final Result<List<File>> picked = await ref
        .read(fileImportServiceProvider)
        .pick(scope: PickerScope.images, allowMultiple: true);

    if (!mounted) return;
    setState(() => _isPicking = false);

    final Failure? failure = picked.failureOrNull;
    if (failure != null) {
      AppFeedback.failure(context, failure);
      return;
    }

    final List<File> found = picked.valueOrNull ?? const <File>[];
    if (found.isEmpty) return;

    // The same picture twice is legal and almost never meant, and a duplicate
    // path would also collide with the `ValueKey` the reorderable list is built
    // on — two rows with one key is a runtime error rather than a cosmetic bug.
    final Set<String> existing = _images.map((File f) => f.path).toSet();
    final List<File> fresh = found
        .where((File f) => existing.add(f.path))
        .toList(growable: false);

    if (fresh.isEmpty) {
      AppFeedback.info(context, 'Those images are already in the list.');
      return;
    }

    setState(() => _images.addAll(fresh));
  }

  Future<void> _convert() async {
    final List<String> paths = _images
        .map((File f) => f.path)
        .toList(growable: false);
    final PageLayout layout = _layout;
    final String typed = _nameController.text.trim();
    final String name = typed.isEmpty
        ? p.basenameWithoutExtension(_images.first.path)
        : typed;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .imagesToPdf(
                paths,
                outputName: name,
                layout: layout,
                toolId: widget.tool.id,
                onProgress: onProgress,
              ),
        );
  }
}

/// One image in the ordered list, with its own thumbnail.
class _ImageRow extends StatelessWidget {
  const _ImageRow({
    required this.file,
    required this.position,
    required this.onRemove,
    super.key,
  });

  final File file;
  final int position;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          borderRadius: AppRadii.rMd,
          color: context.colors.surfaceContainerLow,
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: AppRadii.rXs,
              child: Image.file(
                file,
                width: 44,
                height: 52,
                fit: BoxFit.cover,
                // Decoded to the size it is drawn at. A list of twenty 12-megapixel
                // photographs decoded at full size is hundreds of megabytes of
                // bitmap for forty-four pixels of thumbnail.
                cacheWidth: 132,
                errorBuilder: (BuildContext context, Object _, StackTrace? _) =>
                    Container(
                      width: 44,
                      height: 52,
                      alignment: Alignment.center,
                      color: context.colors.errorContainer,
                      child: Icon(
                        Icons.broken_image_rounded,
                        size: 18,
                        color: context.colors.onErrorContainer,
                      ),
                    ),
              ),
            ),
            AppSpacing.hMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Page $position', style: context.texts.titleSmall),
                  AppSpacing.vXxs,
                  Text(
                    p.basename(file.path),
                    style: context.texts.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Remove this image',
            ),
            const Icon(Icons.drag_handle_rounded),
          ],
        ),
      ),
    );
  }
}
