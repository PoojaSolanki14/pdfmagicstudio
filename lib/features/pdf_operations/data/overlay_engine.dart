import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/services/isolate_runner.dart';
import '../domain/page_overlay.dart';
import 'pdf_engine.dart';

// ---------------------------------------------------------------------------
// Wire types
// ---------------------------------------------------------------------------
//
// [Watermark], [RunningTextSpec] and their parts travel whole. They are
// immutable values of strings, numbers and enums, so they send cleanly, and
// their placement rules — `OverlayAnchor.place`, `PageNumbering.numberFor`,
// `PageNumberStyle.format` — are the *only* implementation of those rules.
// Re-deriving them here from loose fields would let the engine and the screen's
// preview disagree, which is the one thing a preview exists to prevent.

@immutable
class WatermarkRequest {
  const WatermarkRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.watermark,
    this.pageIndices = const <int>[],
    this.password,
  });

  final String sourcePath;
  final String outputPath;
  final Watermark watermark;

  /// Zero-based. Empty means every page.
  final List<int> pageIndices;

  final String? password;
}

@immutable
class RunningTextRequest {
  const RunningTextRequest({
    required this.sourcePath,
    required this.outputPath,
    required this.spec,
    this.pageIndices = const <int>[],
    this.password,
  });

  final String sourcePath;
  final String outputPath;

  /// Tokens that do not depend on the page — `{date}`, `{title}`, `{name}` —
  /// are already resolved by the repository. What arrives here still carries
  /// `{n}` and `{total}`, which only the page loop can answer.
  final RunningTextSpec spec;

  final List<int> pageIndices;
  final String? password;
}

// ---------------------------------------------------------------------------
// Entry points
// ---------------------------------------------------------------------------

/// Stamps a watermark across the chosen pages.
///
/// Drawn into the loaded document's content stream and re-saved, so the
/// original page content, its annotations and its bookmarks survive — the same
/// lossless path delete, rotate and the drawing tools take.
///
/// **The mark goes on top, never behind.** Syncfusion's Flutter API appends to
/// a loaded page's content stream and offers no way to prepend to it, so a
/// watermark cannot be put under the text. That is what the opacity control is
/// for: at 20–30% the page reads normally through the mark, which is what
/// "behind" is usually wanted for anyway.
EngineOutcome runWatermarkJob(IsolateJob<WatermarkRequest> job) {
  final WatermarkRequest request = job.argument;
  final Watermark watermark = request.watermark;

  if (!watermark.isUsable) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  return _overPages(
    job: job,
    sourcePath: request.sourcePath,
    outputPath: request.outputPath,
    password: request.password,
    pageIndices: request.pageIndices,
    label: 'Stamping page',
    draw: (PdfPage page, int pageIndex, int pageCount) =>
        _drawWatermark(page, watermark),
  );
}

/// Writes running text into the top and bottom margins.
///
/// Behind both the page-number tool and the header-and-footer tool: a page
/// number *is* running text whose slot holds `{n}`. One path means one set of
/// rules for fitting text into a slot, and a fix to either tool fixes both.
EngineOutcome runRunningTextJob(IsolateJob<RunningTextRequest> job) {
  final RunningTextRequest request = job.argument;
  final RunningTextSpec spec = request.spec;

  if (!spec.isUsable) {
    return const EngineOutcome.failure(EngineError.emptyResult);
  }

  return _overPages(
    job: job,
    sourcePath: request.sourcePath,
    outputPath: request.outputPath,
    password: request.password,
    pageIndices: request.pageIndices,
    label: 'Numbering page',
    draw: (PdfPage page, int pageIndex, int pageCount) => _drawRunningText(
      page,
      spec,
      pageIndex: pageIndex,
      pageCount: pageCount,
    ),
  );
}

/// The shape both entry points share: open, draw on a set of pages, save.
EngineOutcome _overPages({
  required IsolateJob<Object?> job,
  required String sourcePath,
  required String outputPath,
  required String? password,
  required List<int> pageIndices,
  required String label,
  required void Function(PdfPage page, int pageIndex, int pageCount) draw,
}) {
  final File file = File(sourcePath);
  if (!file.existsSync()) {
    return const EngineOutcome.failure(EngineError.sourceMissing);
  }

  PdfDocument? document;
  try {
    document = openPdf(file, password);
    final int pageCount = document.pages.count;
    if (pageCount == 0) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    final List<int> targets = pageIndices.isEmpty
        ? <int>[for (int i = 0; i < pageCount; i++) i]
        : pageIndices
              .where((int i) => i >= 0 && i < pageCount)
              .toList(growable: false);

    if (targets.isEmpty) {
      return const EngineOutcome.failure(EngineError.emptyResult);
    }

    for (int done = 0; done < targets.length; done++) {
      if (done % 4 == 0) {
        job.report(
          JobProgress(
            fraction: done / targets.length,
            label: '$label ${targets[done] + 1} of $pageCount',
            step: done + 1,
            total: targets.length,
          ),
        );
      }
      draw(document.pages[targets[done]], targets[done], pageCount);
    }

    return writeLoadedPdf(document, outputPath, pageCount: pageCount);
  } on PdfEngineException catch (e) {
    return EngineOutcome.failure(e.error, detail: sourcePath);
  } catch (error) {
    return EngineOutcome.failure(
      classifyPdfError(error),
      detail: error.toString(),
    );
  } finally {
    document?.dispose();
  }
}

// ---------------------------------------------------------------------------
// Watermark
// ---------------------------------------------------------------------------

void _drawWatermark(PdfPage page, Watermark watermark) {
  final Size content = page.size;
  final Size display = displaySizeOf(content, page.rotation);
  final double margin = display.shortestSide * 0.04;

  final PdfGraphics graphics = page.graphics..save();
  try {
    enterDisplaySpace(graphics, page.rotation, content);
    graphics.setTransparency(watermark.opacity.clamp(0.02, 1.0));

    if (watermark.isImage) {
      _drawImageWatermark(graphics, watermark, display, margin);
    } else {
      _drawTextWatermark(graphics, watermark, display, margin);
    }
  } finally {
    graphics.restore();
  }
}

void _drawTextWatermark(
  PdfGraphics graphics,
  Watermark watermark,
  Size display,
  double margin,
) {
  final String text = watermark.text.trim();
  if (text.isEmpty) return;

  // Sized by measurement rather than by a guess: the mark should span the
  // fraction of the page the user asked for whatever the wording is, so
  // "CONFIDENTIAL" and "DRAFT" come out the same width rather than the same
  // point size.
  const double probeSize = 100;
  final PdfFont probe = pdfStandardFont(
    probeSize,
    isBold: watermark.isBold,
    isItalic: watermark.isItalic,
  );
  final double probeWidth = probe.measureString(text).width;
  if (probeWidth <= 0) return;

  final double target = display.width * watermark.sizeFraction;
  final double fontSize = (probeSize * target / probeWidth).clamp(6.0, 650.0);

  final PdfFont font = pdfStandardFont(
    fontSize,
    isBold: watermark.isBold,
    isItalic: watermark.isItalic,
  );
  final Size measured = font.measureString(text);
  final Rect box = watermark.anchor.place(display, measured, margin);

  _rotatedAbout(graphics, box.center, watermark.rotationDegrees, () {
    graphics.drawString(
      text,
      font,
      brush: PdfSolidBrush(pdfColourOf(watermark.colour)),
      bounds: Rect.fromLTWH(
        -measured.width / 2,
        -measured.height / 2,
        measured.width,
        measured.height,
      ),
      format: PdfStringFormat(
        alignment: PdfTextAlignment.center,
        lineAlignment: PdfVerticalAlignment.middle,
        wordWrap: PdfWordWrapType.none,
      ),
    );
  });
}

void _drawImageWatermark(
  PdfGraphics graphics,
  Watermark watermark,
  Size display,
  double margin,
) {
  final File image = File(watermark.imagePath!);
  if (!image.existsSync()) return;

  final PdfBitmap bitmap;
  try {
    bitmap = PdfBitmap(image.readAsBytesSync());
  } catch (_) {
    // An unreadable logo is not worth failing the whole job for; the document
    // comes out unmarked and the user can pick a different file.
    return;
  }
  if (bitmap.width == 0 || bitmap.height == 0) return;

  final double width = display.width * watermark.sizeFraction;
  final double height = width * bitmap.height / bitmap.width;
  final Rect box = watermark.anchor.place(display, Size(width, height), margin);

  _rotatedAbout(graphics, box.center, watermark.rotationDegrees, () {
    graphics.drawImage(
      bitmap,
      Rect.fromLTWH(-width / 2, -height / 2, width, height),
    );
  });
}

/// Runs [draw] in a frame whose origin is [centre], turned by [degrees].
///
/// The rotation is about the placed box's own centre, so turning a watermark
/// pivots it where it sits rather than swinging it off the page.
void _rotatedAbout(
  PdfGraphics graphics,
  Offset centre,
  double degrees,
  VoidCallback draw,
) {
  graphics.save();
  try {
    // Written outermost-first: PDF's `cm` concatenates onto the current matrix,
    // so the transform written *last* is the one applied to the coordinates
    // first. Translate then rotate therefore means "rotate the point, then move
    // it to the anchor", which is what rotating about a centre is.
    graphics
      ..translateTransform(centre.dx, centre.dy)
      ..rotateTransform(degrees);
    draw();
  } finally {
    graphics.restore();
  }
}

// ---------------------------------------------------------------------------
// Running text
// ---------------------------------------------------------------------------

void _drawRunningText(
  PdfPage page,
  RunningTextSpec spec, {
  required int pageIndex,
  required int pageCount,
}) {
  final Size content = page.size;
  final Size display = displaySizeOf(content, page.rotation);

  final int? number = spec.numbering.numberFor(pageIndex + 1);

  // A page before numbering starts still gets its header — it simply has no
  // number to put in it. Slots that would resolve to a bare number are dropped
  // rather than drawn as "Page ".
  final TextBand header = _resolveBand(
    spec.header,
    number: number,
    pageCount: pageCount,
    style: spec.numbering.style,
  );
  final TextBand footer = _resolveBand(
    spec.footer,
    number: number,
    pageCount: pageCount,
    style: spec.numbering.style,
  );
  if (header.isEmpty && footer.isEmpty) return;

  final double margin = (display.shortestSide * spec.marginFraction).clamp(
    6.0,
    display.shortestSide / 3,
  );
  final double usable = display.width - margin * 2;
  if (usable <= 12) return;

  final PdfGraphics graphics = page.graphics..save();
  try {
    enterDisplaySpace(graphics, page.rotation, content);

    final PdfBrush brush = PdfSolidBrush(pdfColourOf(spec.colour));
    final double nominal = (display.height * spec.fontFraction).clamp(
      5.0,
      60.0,
    );

    for (final (TextBand band, bool isTop) in <(TextBand, bool)>[
      (header, true),
      (footer, false),
    ]) {
      if (band.isEmpty) continue;

      final PdfFont font = _fittedFont(band, spec, nominal, usable);
      final double lineHeight = font.height;
      final double top = isTop ? margin : display.height - margin - lineHeight;

      for (final (int position, String text) in band.slots) {
        graphics.drawString(
          text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(margin, top, usable, lineHeight),
          format: PdfStringFormat(
            alignment: switch (position) {
              < 0 => PdfTextAlignment.left,
              0 => PdfTextAlignment.center,
              _ => PdfTextAlignment.right,
            },
            lineAlignment: PdfVerticalAlignment.middle,
            wordWrap: PdfWordWrapType.none,
          ),
        );
      }
    }
  } finally {
    graphics.restore();
  }
}

/// Substitutes the per-page tokens, dropping slots that need a number the page
/// does not have.
TextBand _resolveBand(
  TextBand band, {
  required int? number,
  required int pageCount,
  required PageNumberStyle style,
}) {
  String slot(String text) {
    if (text.trim().isEmpty) return '';
    final bool needsNumber = text.contains(OverlayToken.page);
    if (needsNumber && number == null) return '';
    return OverlayToken.resolvePage(
      text,
      number: number ?? 0,
      total: pageCount,
      style: style,
    );
  }

  return TextBand(
    left: slot(band.left),
    centre: slot(band.centre),
    right: slot(band.right),
  );
}

/// Shrinks the font until the band's slots fit side by side.
///
/// All three slots are drawn across the full usable width with different
/// alignments, so a long left slot and a long right slot would otherwise
/// collide in the middle. Measuring first and shrinking once is cheaper than
/// the alternative — clipping — which loses the end of a title silently.
PdfFont _fittedFont(
  TextBand band,
  RunningTextSpec spec,
  double nominal,
  double usable,
) {
  PdfFont font = pdfStandardFont(
    nominal,
    isBold: spec.isBold,
    isItalic: spec.isItalic,
  );

  double total = 0;
  for (final (int _, String text) in band.slots) {
    total += font.measureString(text).width;
  }
  // A little air between neighbouring slots, so "Title" and "Page 3" do not
  // touch when they exactly fill the line.
  total += band.slots.length * nominal;

  if (total <= usable || total <= 0) return font;

  final double shrunk = (nominal * usable / total).clamp(4.0, nominal);
  font = pdfStandardFont(shrunk, isBold: spec.isBold, isItalic: spec.isItalic);
  return font;
}
