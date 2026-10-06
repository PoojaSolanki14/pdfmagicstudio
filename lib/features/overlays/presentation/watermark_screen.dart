import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/pdf_tool_catalog.dart';
import '../../../core/extensions/build_context_x.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../pdf_operations/domain/page_overlay.dart';
import '../../pdf_operations/domain/page_selection.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../../pdf_operations/presentation/widgets/page_range_field.dart';
import '../../pdf_operations/presentation/widgets/single_source_tool.dart';
import '../../pdf_operations/presentation/widgets/tool_scaffold.dart';
import '../../pdf_operations/providers/pdf_operations_providers.dart';
import 'widgets/anchor_picker.dart';
import 'widgets/page_pager.dart';
import 'widgets/page_preview.dart';

/// Stamps text or an image across the pages.
///
/// Everything is adjusted against a real rendered page rather than a diagram,
/// because a watermark is a judgement about legibility — "can I still read the
/// document through this" — and no abstraction answers that. The preview places
/// the mark with the same [OverlayAnchor.place] the engine uses, so what is on
/// screen is where it lands.
///
/// The one thing the preview cannot promise is the typeface: the engine writes
/// Helvetica and the preview paints with the app's font, so a long word may
/// break slightly differently. Position, size, angle and opacity are exact.
class WatermarkScreen extends ConsumerStatefulWidget {
  const WatermarkScreen({required this.tool, super.key});

  final PdfTool tool;

  @override
  ConsumerState<WatermarkScreen> createState() => _WatermarkScreenState();
}

class _WatermarkScreenState extends ConsumerState<WatermarkScreen>
    with SingleSourceToolState<WatermarkScreen> {
  static const List<int> _palette = <int>[
    0xFF9E9E9E,
    0xFFE53935,
    0xFF1E88E5,
    0xFF43A047,
    0xFFFB8C00,
    0xFF000000,
  ];

  static const List<String> _phrases = <String>[
    'CONFIDENTIAL',
    'DRAFT',
    'COPY',
    'DO NOT COPY',
    'SAMPLE',
  ];

  final TextEditingController _text = TextEditingController(
    text: 'CONFIDENTIAL',
  );

  Watermark _watermark = const Watermark(text: 'CONFIDENTIAL');
  PageSelection _pages = PageSelection.empty;
  bool _limitPages = false;
  int _previewIndex = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  void onSourceChanged(SourceDocument? source) => setState(() {
    _pages = PageSelection.empty;
    _limitPages = false;
    _previewIndex = 0;
  });

  PageSelection get _targets => _limitPages ? _pages : PageSelection.empty;

  bool get _canStamp =>
      hasSource && _watermark.isUsable && (!_limitPages || _pages.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final SourceDocument? doc = source;

    return ToolScaffold(
      tool: widget.tool,
      actionLabel: 'Stamp and save',
      actionIcon: Icons.branding_watermark_rounded,
      onAction: _canStamp ? _stamp : null,
      summary: _summary,
      onResultDismissed: () => onSourceChanged(source),
      body: doc == null
          ? ToolSourcePrompt(tool: widget.tool, onChoose: chooseSource)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ToolSourceHeader(source: doc, onChange: chooseSource),
                AppSpacing.vLg,

                PagePreview(
                  file: doc.file,
                  pageIndex: _previewIndex,
                  overlayBuilder: (BuildContext context, Size page) =>
                      _WatermarkOverlay(watermark: _watermark, page: page),
                ),
                AppSpacing.vSm,
                PagePager(
                  index: _previewIndex,
                  pageCount: doc.pageCount,
                  onChanged: (int next) => setState(() => _previewIndex = next),
                ),

                AppSpacing.vXl,
                _buildContentControls(),

                AppSpacing.vXxl,
                AnchorPicker(
                  anchor: _watermark.anchor,
                  onChanged: (OverlayAnchor next) =>
                      _update(_watermark.copyWith(anchor: next)),
                ),

                AppSpacing.vXl,
                _Slider(
                  label: 'Size',
                  value: _watermark.sizeFraction,
                  min: 0.15,
                  max: 1.0,
                  readout:
                      '${(_watermark.sizeFraction * 100).round()}% '
                      'of the page width',
                  onChanged: (double next) =>
                      _update(_watermark.copyWith(sizeFraction: next)),
                ),
                _Slider(
                  label: 'Opacity',
                  value: _watermark.opacity,
                  min: 0.05,
                  max: 1.0,
                  readout: '${(_watermark.opacity * 100).round()}%',
                  onChanged: (double next) =>
                      _update(_watermark.copyWith(opacity: next)),
                ),
                _Slider(
                  label: 'Angle',
                  value: _watermark.rotationDegrees,
                  min: -90,
                  max: 90,
                  divisions: 36,
                  readout: '${_watermark.rotationDegrees.round()}°',
                  onChanged: (double next) => _update(
                    _watermark.copyWith(rotationDegrees: next.roundToDouble()),
                  ),
                ),

                AppSpacing.vXl,
                _buildScopeControls(doc),
              ],
            ),
    );
  }

  Widget _buildContentControls() {
    if (_watermark.isImage) {
      return _ImageChosen(
        path: _watermark.imagePath!,
        onRemove: () => _update(_watermark.copyWith(clearImage: true)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _text,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Watermark text',
            prefixIcon: Icon(Icons.title_rounded),
          ),
          onChanged: (String value) =>
              _update(_watermark.copyWith(text: value)),
        ),
        AppSpacing.vMd,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final String phrase in _phrases)
              ActionChip(
                label: Text(phrase),
                onPressed: () {
                  _text.text = phrase;
                  _update(_watermark.copyWith(text: phrase));
                },
              ),
          ],
        ),
        AppSpacing.vLg,
        _ColourRow(
          selected: _watermark.colour,
          colours: _palette,
          onChanged: (int next) => _update(_watermark.copyWith(colour: next)),
        ),
        AppSpacing.vMd,
        Row(
          children: <Widget>[
            FilterChip(
              label: const Text('Bold'),
              selected: _watermark.isBold,
              onSelected: (bool next) =>
                  _update(_watermark.copyWith(isBold: next)),
            ),
            AppSpacing.hSm,
            FilterChip(
              label: const Text('Italic'),
              selected: _watermark.isItalic,
              onSelected: (bool next) =>
                  _update(_watermark.copyWith(isItalic: next)),
            ),
            const Spacer(),
            TextButton.icon(
              icon: const Icon(Icons.image_rounded, size: 18),
              label: const Text('Use an image'),
              onPressed: _chooseImage,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScopeControls(SourceDocument doc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _limitPages,
          title: const Text('Only stamp certain pages'),
          subtitle: Text(
            _limitPages
                ? 'Everything else is left untouched'
                : 'All ${doc.pageCount} pages will be stamped',
            style: context.texts.bodySmall,
          ),
          onChanged: (bool next) => setState(() {
            _limitPages = next;
            if (!next) _pages = PageSelection.empty;
          }),
        ),
        if (_limitPages) ...<Widget>[
          AppSpacing.vMd,
          PageRangeField(
            key: ValueKey<String>('watermark-pages#${doc.path}'),
            pageCount: doc.pageCount,
            onChanged: (PageSelection? next) =>
                setState(() => _pages = next ?? PageSelection.empty),
          ),
        ],
      ],
    );
  }

  void _update(Watermark next) => setState(() => _watermark = next);

  Future<void> _chooseImage() async {
    // `pickFile` rather than `pickFiles`: file_picker 12 split single-file
    // selection out, and a watermark is one image.
    final PlatformFile? picked = await FilePicker.pickFile(
      type: FileType.image,
    );
    final String? path = picked?.path;
    if (path == null || !mounted) return;

    if (!File(path).existsSync()) {
      AppFeedback.error(context, 'That image could not be read.');
      return;
    }
    // An image mark is centred and upright by default: a rotated logo reads as
    // a mistake in a way rotated words do not.
    _update(
      _watermark.copyWith(
        imagePath: path,
        rotationDegrees: 0,
        sizeFraction: 0.4,
        opacity: 0.35,
      ),
    );
  }

  String get _summary {
    if (!hasSource) return 'Choose a PDF to watermark';
    if (!_watermark.isUsable) return 'Type some text, or choose an image';
    if (_limitPages && _pages.isEmpty) return 'Choose which pages to stamp';

    final String scope = _limitPages
        ? '${_pages.length} of $pageCount pages'
        : 'all $pageCount pages';
    return '${_watermark.describe()} · $scope';
  }

  Future<void> _stamp() async {
    final SourceDocument doc = source!;
    final Watermark watermark = _watermark;
    final PageSelection targets = _targets;

    await ref
        .read(pdfJobProvider.notifier)
        .run(
          toolId: widget.tool.id,
          operation: (JobProgressCallback onProgress) => ref
              .read(pdfOperationsRepositoryProvider)
              .addWatermark(
                doc,
                watermark,
                selection: targets,
                onProgress: onProgress,
              ),
        );
  }
}

/// Paints the mark over the preview, using the domain's own placement rule.
class _WatermarkOverlay extends StatelessWidget {
  const _WatermarkOverlay({required this.watermark, required this.page});

  final Watermark watermark;
  final Size page;

  @override
  Widget build(BuildContext context) {
    if (!watermark.isUsable || page.isEmpty) return const SizedBox.shrink();

    final double margin = page.shortestSide * 0.04;
    final Color colour = Color(watermark.colour);

    if (watermark.isImage) {
      final double width = page.width * watermark.sizeFraction;
      // The preview cannot know the image's aspect ratio without decoding it,
      // so it reserves a square and lets `BoxFit.contain` letterbox inside.
      // The engine uses the real ratio; the difference is at most the empty
      // space around a wide logo.
      final Rect box = watermark.anchor.place(page, Size(width, width), margin);
      return _Positioned(
        box: box,
        rotation: watermark.rotationDegrees,
        child: Opacity(
          opacity: watermark.opacity,
          child: Image.file(File(watermark.imagePath!), fit: BoxFit.contain),
        ),
      );
    }

    final String text = watermark.text.trim();
    final TextStyle style = TextStyle(
      color: colour.withValues(alpha: watermark.opacity),
      fontWeight: watermark.isBold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: watermark.isItalic ? FontStyle.italic : FontStyle.normal,
    );

    // Sized by measurement, exactly as the engine does it: pick the point size
    // that makes the string span the requested fraction of the page width.
    final TextPainter probe = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(fontSize: 100)),
      textDirection: TextDirection.ltr,
    )..layout();
    if (probe.width <= 0) return const SizedBox.shrink();

    final double fontSize =
        (100 * page.width * watermark.sizeFraction / probe.width).clamp(
          4.0,
          400.0,
        );

    final TextPainter measured = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final Rect box = watermark.anchor.place(
      page,
      Size(measured.width, measured.height),
      margin,
    );

    return _Positioned(
      box: box,
      rotation: watermark.rotationDegrees,
      child: Text(
        text,
        style: style.copyWith(fontSize: fontSize),
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// Places [child] in [box] and turns it about the box's centre — the same
/// pivot the engine rotates about.
class _Positioned extends StatelessWidget {
  const _Positioned({
    required this.box,
    required this.rotation,
    required this.child,
  });

  final Rect box;
  final double rotation;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: box,
    child: Transform.rotate(
      angle: rotation * 3.1415926535897932 / 180,
      child: child,
    ),
  );
}

class _ImageChosen extends StatelessWidget {
  const _ImageChosen({required this.path, required this.onRemove});

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadii.rMd,
        color: context.colors.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: AppRadii.rXs,
            child: Image.file(
              File(path),
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image_rounded),
            ),
          ),
          AppSpacing.hMd,
          Expanded(
            child: Text(
              'Image watermark',
              style: context.texts.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(onPressed: onRemove, child: const Text('Use text')),
        ],
      ),
    );
  }
}

class _ColourRow extends StatelessWidget {
  const _ColourRow({
    required this.selected,
    required this.colours,
    required this.onChanged,
  });

  final int selected;
  final List<int> colours;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final int colour in colours)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Semantics(
              button: true,
              selected: colour == selected,
              child: InkResponse(
                onTap: () => onChanged(colour),
                radius: 24,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(colour),
                    border: Border.all(
                      color: colour == selected
                          ? context.colors.primary
                          : context.colors.outlineVariant,
                      width: colour == selected ? 3 : 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Slider extends StatelessWidget {
  const _Slider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.readout,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String readout;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: context.texts.titleSmall),
            Text(
              readout,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
