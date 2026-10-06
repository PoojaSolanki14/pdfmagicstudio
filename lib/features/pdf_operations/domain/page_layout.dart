import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// The paper an assembled page is built on.
///
/// `fitToImage` is first and is the default because it is the honest one for a
/// scan: the captured page already *is* the document, and forcing it onto A4
/// either letterboxes it or crops it. Fixed sizes matter when the output has to
/// print or match a stack of existing paper.
enum PageSizing {
  fitToImage('Match the image', null),
  a4('A4', Size(595, 842)),
  letter('Letter', Size(612, 792)),
  legal('Legal', Size(612, 1008));

  const PageSizing(this.label, this.points);

  final String label;

  /// Portrait dimensions in PDF points, or null when the image decides.
  final Size? points;

  bool get isFixed => points != null;
}

/// Which way up a fixed-size page is turned.
enum PageOrientationChoice {
  auto('Match each image'),
  portrait('Portrait'),
  landscape('Landscape');

  const PageOrientationChoice(this.label);

  final String label;
}

/// How an image is placed when the page is not its shape.
enum ImageFit {
  /// The whole image is visible; unused paper is left blank.
  contain('Fit the whole image'),

  /// The page is filled and the overflowing edges are cropped.
  cover('Fill the page');

  const ImageFit(this.label);

  final String label;
}

/// Everything that decides what an assembled page looks like.
@immutable
class PageLayout extends Equatable {
  const PageLayout({
    this.sizing = PageSizing.fitToImage,
    this.orientation = PageOrientationChoice.auto,
    this.fit = ImageFit.contain,
    this.marginPoints = 0,
  });

  /// Scans: no paper size, no margin. The captured page is the page.
  static const PageLayout scan = PageLayout();

  /// A conventional document: A4 with a 36pt (half inch) margin.
  static const PageLayout document = PageLayout(
    sizing: PageSizing.a4,
    marginPoints: 36,
  );

  final PageSizing sizing;
  final PageOrientationChoice orientation;
  final ImageFit fit;

  /// Blank border on all four sides, in points. Ignored when [sizing] is
  /// `fitToImage`, where a margin would only pad the scan with white.
  final double marginPoints;

  double get effectiveMargin =>
      sizing.isFixed ? marginPoints.clamp(0.0, 200.0) : 0.0;

  PageLayout copyWith({
    PageSizing? sizing,
    PageOrientationChoice? orientation,
    ImageFit? fit,
    double? marginPoints,
  }) => PageLayout(
    sizing: sizing ?? this.sizing,
    orientation: orientation ?? this.orientation,
    fit: fit ?? this.fit,
    marginPoints: marginPoints ?? this.marginPoints,
  );

  /// The page size for an image of [imageWidth] × [imageHeight] pixels.
  ///
  /// Pure, so the same rule drives the engine and any preview the UI draws —
  /// a preview that disagrees with the output is worse than no preview.
  Size pageSizeFor(int imageWidth, int imageHeight) {
    final Size? fixed = sizing.points;
    if (fixed == null) {
      // Pixels are treated as points at 72dpi. A 2400×3200 capture becomes a
      // 2400×3200pt page — large, but the ratio is what matters and the image
      // is embedded at its own resolution either way.
      return _fromPixels(imageWidth, imageHeight);
    }

    final bool wantsLandscape = switch (orientation) {
      PageOrientationChoice.portrait => false,
      PageOrientationChoice.landscape => true,
      PageOrientationChoice.auto => imageWidth > imageHeight,
    };

    return wantsLandscape ? Size(fixed.height, fixed.width) : fixed;
  }

  /// Where the image sits on a page of [pageSize].
  Rect placementFor(Size pageSize, int imageWidth, int imageHeight) {
    final double margin = effectiveMargin;
    final Rect box = Rect.fromLTWH(
      margin,
      margin,
      (pageSize.width - margin * 2).clamp(1.0, double.infinity),
      (pageSize.height - margin * 2).clamp(1.0, double.infinity),
    );

    if (imageWidth <= 0 || imageHeight <= 0) return box;

    final double imageRatio = imageWidth / imageHeight;
    final double boxRatio = box.width / box.height;

    // `cover` deliberately returns a rectangle larger than the box; the caller
    // clips to the page, which is what crops the overflow.
    final bool matchWidth = switch (fit) {
      ImageFit.contain => imageRatio > boxRatio,
      ImageFit.cover => imageRatio < boxRatio,
    };

    final double width = matchWidth ? box.width : box.height * imageRatio;
    final double height = matchWidth ? box.width / imageRatio : box.height;

    return Rect.fromLTWH(
      box.left + (box.width - width) / 2,
      box.top + (box.height - height) / 2,
      width,
      height,
    );
  }

  /// Caps a fit-to-image page at a sane point size.
  ///
  /// A 108-megapixel phone camera would otherwise produce a page metres across.
  /// Nothing about the output changes visually — the image keeps every pixel —
  /// but the page box stays a number other software will accept.
  static Size _fromPixels(int width, int height) {
    const double maxEdge = 2000;
    final double longest = width > height
        ? width.toDouble()
        : height.toDouble();
    if (longest <= maxEdge || longest == 0) {
      return Size(width.toDouble(), height.toDouble());
    }
    final double scale = maxEdge / longest;
    return Size(width * scale, height * scale);
  }

  @override
  List<Object?> get props => <Object?>[sizing, orientation, fit, marginPoints];
}
