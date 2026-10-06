import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_layout.dart';

void main() {
  group('PageSizing', () {
    test('only fitToImage lets the image decide', () {
      expect(PageSizing.fitToImage.isFixed, isFalse);
      expect(PageSizing.a4.isFixed, isTrue);
      expect(PageSizing.a4.points, const Size(595, 842));
    });
  });

  group('pageSizeFor — fit to image', () {
    const PageLayout layout = PageLayout.scan;

    test('takes the image dimensions as points', () {
      expect(layout.pageSizeFor(800, 1200), const Size(800, 1200));
    });

    test('caps an enormous capture while keeping its aspect ratio', () {
      // A 108MP phone camera would otherwise produce a page metres across.
      final Size size = layout.pageSizeFor(12000, 9000);
      expect(size.width, closeTo(2000, 0.001));
      expect(size.height, closeTo(1500, 0.001));
      expect(size.width / size.height, closeTo(12000 / 9000, 1e-9));
    });

    test('leaves an image at the cap untouched', () {
      expect(layout.pageSizeFor(2000, 1000), const Size(2000, 1000));
    });
  });

  group('pageSizeFor — fixed paper', () {
    test('auto orientation follows the image', () {
      const PageLayout layout = PageLayout(sizing: PageSizing.a4);
      expect(layout.pageSizeFor(800, 1200), const Size(595, 842));
      expect(layout.pageSizeFor(1200, 800), const Size(842, 595));
    });

    test('an explicit orientation overrides the image', () {
      const PageLayout portrait = PageLayout(
        sizing: PageSizing.a4,
        orientation: PageOrientationChoice.portrait,
      );
      const PageLayout landscape = PageLayout(
        sizing: PageSizing.a4,
        orientation: PageOrientationChoice.landscape,
      );

      // A landscape image, forced portrait, stays portrait.
      expect(portrait.pageSizeFor(1200, 800), const Size(595, 842));
      expect(landscape.pageSizeFor(800, 1200), const Size(842, 595));
    });

    test('a square image is treated as portrait', () {
      const PageLayout layout = PageLayout(sizing: PageSizing.letter);
      expect(layout.pageSizeFor(1000, 1000), const Size(612, 792));
    });
  });

  group('margins', () {
    test('are ignored when the image decides the page', () {
      // A margin on a fit-to-image page would only pad the scan with white.
      const PageLayout layout = PageLayout(marginPoints: 40);
      expect(layout.effectiveMargin, 0);
    });

    test('apply on fixed paper', () {
      expect(PageLayout.document.effectiveMargin, 36);
    });

    test('are clamped to something sane', () {
      const PageLayout layout = PageLayout(
        sizing: PageSizing.a4,
        marginPoints: 5000,
      );
      expect(layout.effectiveMargin, 200);
    });
  });

  group('placementFor — contain', () {
    const PageLayout layout = PageLayout(sizing: PageSizing.a4);
    const Size page = Size(600, 800);

    test('an image of the same shape fills the page exactly', () {
      final Rect rect = layout.placementFor(page, 600, 800);
      expect(rect.left, closeTo(0, 0.001));
      expect(rect.top, closeTo(0, 0.001));
      expect(rect.width, closeTo(600, 0.001));
      expect(rect.height, closeTo(800, 0.001));
    });

    test('a wider image letterboxes vertically', () {
      final Rect rect = layout.placementFor(page, 1200, 600);
      expect(rect.width, closeTo(600, 0.001));
      expect(rect.height, closeTo(300, 0.001));
      // Centred: equal blank above and below.
      expect(rect.top, closeTo(250, 0.001));
      expect(page.height - rect.bottom, closeTo(250, 0.001));
    });

    test('a taller image pillarboxes horizontally', () {
      final Rect rect = layout.placementFor(page, 400, 1600);
      expect(rect.height, closeTo(800, 0.001));
      expect(rect.width, closeTo(200, 0.001));
      expect(rect.left, closeTo(200, 0.001));
    });

    test('the whole image always fits inside the page', () {
      final Rect rect = layout.placementFor(page, 1200, 600);
      expect(rect.width <= page.width, isTrue);
      expect(rect.height <= page.height, isTrue);
    });
  });

  group('placementFor — cover', () {
    const PageLayout layout = PageLayout(
      sizing: PageSizing.a4,
      fit: ImageFit.cover,
    );
    const Size page = Size(600, 800);

    test('a wider image overflows sideways so the page is filled', () {
      final Rect rect = layout.placementFor(page, 1200, 600);
      expect(rect.height, closeTo(800, 0.001));
      expect(rect.width, closeTo(1600, 0.001));
      // Deliberately wider than the page; the engine clips it.
      expect(rect.left, closeTo(-500, 0.001));
    });

    test('a taller image overflows vertically', () {
      final Rect rect = layout.placementFor(page, 400, 1600);
      expect(rect.width, closeTo(600, 0.001));
      expect(rect.height, closeTo(2400, 0.001));
    });

    test('the page is always covered', () {
      final Rect rect = layout.placementFor(page, 1200, 600);
      expect(rect.width >= page.width, isTrue);
      expect(rect.height >= page.height, isTrue);
    });
  });

  group('placementFor — margins and degenerate input', () {
    test('a margin insets the image and it stays centred in what is left', () {
      // The image matches the *page* ratio, but a margin makes the content box
      // a different shape (528 × 728), so a contained image cannot fill both
      // axes. It spans the width and centres in the remaining height.
      final Rect rect = PageLayout.document.placementFor(
        const Size(600, 800),
        600,
        800,
      );
      expect(rect.left, closeTo(36, 0.001));
      expect(rect.width, closeTo(528, 0.001));
      expect(rect.height, closeTo(704, 0.001));
      expect(rect.top, closeTo(48, 0.001));

      // Whatever the centring, the image never crosses the margin.
      expect(rect.top >= 36, isTrue);
      expect(rect.bottom <= 800 - 36, isTrue);
    });

    test('a zero-sized image falls back to the content box', () {
      final Rect rect = PageLayout.scan.placementFor(
        const Size(600, 800),
        0,
        0,
      );
      expect(rect.width, closeTo(600, 0.001));
      expect(rect.height, closeTo(800, 0.001));
    });
  });

  test('copyWith changes one field at a time', () {
    const PageLayout base = PageLayout.scan;
    expect(base.copyWith(sizing: PageSizing.legal).sizing, PageSizing.legal);
    expect(base.copyWith(sizing: PageSizing.legal).fit, base.fit);
    expect(base.copyWith(fit: ImageFit.cover).fit, ImageFit.cover);
  });
}
