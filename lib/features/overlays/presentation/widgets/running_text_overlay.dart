import 'package:flutter/material.dart';

import '../../../pdf_operations/domain/page_overlay.dart';

/// Paints a [RunningTextSpec] over a page preview.
///
/// Deliberately the twin of `_drawRunningText` in `overlay_engine.dart`: the
/// same margin rule, the same font fraction, the same three slots across the
/// same usable width. Where the two must differ is the typeface — the engine
/// writes Helvetica and this paints the app's font — so a long slot can wrap
/// differently by a character or two. Position is exact, which is what someone
/// checking a header is looking at.
class RunningTextOverlay extends StatelessWidget {
  const RunningTextOverlay({
    required this.spec,
    required this.page,
    required this.pageIndex,
    required this.pageCount,
    required this.documentName,
    super.key,
  });

  final RunningTextSpec spec;

  /// The preview's size in logical pixels.
  final Size page;

  final int pageIndex;
  final int pageCount;
  final String documentName;

  @override
  Widget build(BuildContext context) {
    if (page.isEmpty || !spec.isUsable) return const SizedBox.shrink();

    final double margin = (page.shortestSide * spec.marginFraction).clamp(
      4.0,
      page.shortestSide / 3,
    );
    final double fontSize = (page.height * spec.fontFraction).clamp(5.0, 40.0);

    final TextStyle style = TextStyle(
      fontSize: fontSize,
      color: Color(spec.colour),
      fontWeight: spec.isBold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: spec.isItalic ? FontStyle.italic : FontStyle.normal,
    );

    final TextBand header = _resolve(spec.header);
    final TextBand footer = _resolve(spec.footer);

    return Stack(
      children: <Widget>[
        if (header.isNotEmpty)
          _band(band: header, style: style, margin: margin, isTop: true),
        if (footer.isNotEmpty)
          _band(band: footer, style: style, margin: margin, isTop: false),
      ],
    );
  }

  Widget _band({
    required TextBand band,
    required TextStyle style,
    required double margin,
    required bool isTop,
  }) {
    final double height = style.fontSize! * 1.4;

    return Positioned(
      left: margin,
      right: margin,
      top: isTop ? margin : null,
      bottom: isTop ? null : margin,
      height: height,
      child: Stack(
        children: <Widget>[
          for (final (int position, String text) in band.slots)
            Align(
              alignment: switch (position) {
                < 0 => Alignment.centerLeft,
                0 => Alignment.center,
                _ => Alignment.centerRight,
              },
              child: Text(
                text,
                style: style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  /// Resolves both halves of the token substitution, so the preview shows the
  /// finished line rather than the template the user typed.
  TextBand _resolve(TextBand band) {
    final int? number = spec.numbering.numberFor(pageIndex + 1);

    String slot(String text) {
      if (text.trim().isEmpty) return '';

      final String withStatics = OverlayToken.resolveStatic(
        text,
        date: OverlayToken.formatDate(DateTime.now()),
        title: documentName,
        fileName: '$documentName.pdf',
      );

      // A page before numbering begins carries no number, and the engine drops
      // the slot rather than drawing "Page ". The preview has to agree, or the
      // user sets a start page and sees nothing change.
      if (withStatics.contains(OverlayToken.page) && number == null) return '';

      return OverlayToken.resolvePage(
        withStatics,
        number: number ?? 0,
        total: pageCount,
        style: spec.numbering.style,
      );
    }

    return TextBand(
      left: slot(band.left),
      centre: slot(band.centre),
      right: slot(band.right),
    );
  }
}
