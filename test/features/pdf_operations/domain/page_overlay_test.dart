import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_magic_studio/features/pdf_operations/domain/page_overlay.dart';

void main() {
  group('PageNumberStyle', () {
    test('arabic is the number itself', () {
      expect(PageNumberStyle.arabic.format(7), '7');
    });

    test('roman uses the subtractive form', () {
      expect(PageNumberStyle.romanUpper.format(4), 'IV');
      expect(PageNumberStyle.romanUpper.format(9), 'IX');
      expect(PageNumberStyle.romanUpper.format(40), 'XL');
      expect(PageNumberStyle.romanUpper.format(1987), 'MCMLXXXVII');
    });

    test('lower-case roman is the same numeral', () {
      expect(PageNumberStyle.romanLower.format(14), 'xiv');
    });

    test('roman falls back to digits past what the notation expresses', () {
      expect(PageNumberStyle.romanUpper.format(3999), 'MMMCMXCIX');
      expect(PageNumberStyle.romanUpper.format(4000), '4000');
    });

    test('letters count like spreadsheet columns, not base 26', () {
      expect(PageNumberStyle.letterUpper.format(1), 'A');
      expect(PageNumberStyle.letterUpper.format(26), 'Z');
      expect(PageNumberStyle.letterUpper.format(27), 'AA');
      expect(PageNumberStyle.letterUpper.format(28), 'AB');
      expect(PageNumberStyle.letterUpper.format(52), 'AZ');
      expect(PageNumberStyle.letterUpper.format(53), 'BA');
    });

    test('a number below one has no numeral, so it stays a number', () {
      expect(PageNumberStyle.romanUpper.format(0), '0');
    });
  });

  group('PageNumbering', () {
    test('numbers from one by default', () {
      expect(PageNumbering.standard.numberFor(1), 1);
      expect(PageNumbering.standard.numberFor(9), 9);
    });

    test('pages before the start carry no number at all', () {
      const PageNumbering numbering = PageNumbering(firstNumberedPage: 3);
      expect(numbering.numberFor(1), isNull);
      expect(numbering.numberFor(2), isNull);
      expect(numbering.numberFor(3), 1);
      expect(numbering.numberFor(4), 2);
    });

    test('a continued chapter starts where it left off', () {
      const PageNumbering numbering = PageNumbering(
        startAt: 47,
        firstNumberedPage: 2,
      );
      expect(numbering.numberFor(1), isNull);
      expect(numbering.numberFor(2), 47);
      expect(numbering.numberFor(5), 50);
    });
  });

  group('OverlayAnchor.place', () {
    const Size page = Size(400, 600);
    const Size box = Size(100, 40);
    const double margin = 20;

    test('a corner sits at the margin', () {
      expect(
        OverlayAnchor.topLeft.place(page, box, margin),
        const Rect.fromLTWH(20, 20, 100, 40),
      );
    });

    test('the opposite corner is inset from the far edges', () {
      expect(
        OverlayAnchor.bottomRight.place(page, box, margin),
        const Rect.fromLTWH(280, 540, 100, 40),
      );
    });

    test('the centre ignores the margin entirely', () {
      expect(
        OverlayAnchor.centre.place(page, box, margin),
        const Rect.fromLTWH(150, 280, 100, 40),
      );
    });

    test('a centred edge is centred on one axis and inset on the other', () {
      expect(
        OverlayAnchor.bottomCentre.place(page, box, margin),
        const Rect.fromLTWH(150, 540, 100, 40),
      );
    });

    test('top and bottom are what the running-text bands ask about', () {
      expect(OverlayAnchor.topCentre.isTop, isTrue);
      expect(OverlayAnchor.topCentre.isBottom, isFalse);
      expect(OverlayAnchor.bottomLeft.isBottom, isTrue);
      expect(OverlayAnchor.centre.isTop, isFalse);
      expect(OverlayAnchor.centre.isBottom, isFalse);
    });
  });

  group('TextBand', () {
    test('an anchor decides which slot the page-number tool fills', () {
      expect(TextBand.at(OverlayAnchor.bottomLeft, '{n}').left, '{n}');
      expect(TextBand.at(OverlayAnchor.bottomCentre, '{n}').centre, '{n}');
      expect(TextBand.at(OverlayAnchor.topRight, '{n}').right, '{n}');
    });

    test('whitespace is not content', () {
      expect(const TextBand(left: '   ').isEmpty, isTrue);
      expect(const TextBand(left: 'Report').isNotEmpty, isTrue);
    });

    test('slots come back in reading order, with their positions', () {
      const TextBand band = TextBand(left: 'Report', right: '{n}');
      expect(band.slots, <(int, String)>[(-1, 'Report'), (1, '{n}')]);
    });

    test('an empty slot is skipped rather than drawn blank', () {
      const TextBand band = TextBand(centre: 'Draft', right: '  ');
      expect(band.slots.length, 1);
      expect(band.slots.single.$1, 0);
    });
  });

  group('OverlayToken', () {
    test('resolves the tokens the engine cannot answer', () {
      expect(
        OverlayToken.resolveStatic(
          '{title} — {date}',
          date: '29/07/2026',
          title: 'Report',
          fileName: 'Report.pdf',
        ),
        'Report — 29/07/2026',
      );
    });

    test('resolves the per-page tokens in the chosen style', () {
      expect(
        OverlayToken.resolvePage(
          'Page {n} of {total}',
          number: 3,
          total: 12,
          style: PageNumberStyle.romanLower,
        ),
        'Page iii of xii',
      );
    });

    test('leaves unknown braces alone rather than eating them', () {
      expect(
        OverlayToken.resolvePage(
          '{chapter} {n}',
          number: 2,
          total: 4,
          style: PageNumberStyle.arabic,
        ),
        '{chapter} 2',
      );
    });

    test('formats a date day-first, zero padded', () {
      expect(OverlayToken.formatDate(DateTime(2026, 4, 3)), '03/04/2026');
    });
  });

  group('RunningTextSpec', () {
    test('is unusable until a slot carries something', () {
      expect(const RunningTextSpec().isUsable, isFalse);
      expect(
        const RunningTextSpec(footer: TextBand(centre: '{n}')).isUsable,
        isTrue,
      );
    });

    test('knows when a page needs its number counted', () {
      expect(
        const RunningTextSpec(header: TextBand(left: 'Draft')).usesNumbering,
        isFalse,
      );
      expect(
        const RunningTextSpec(
          footer: TextBand(right: 'Page {n}'),
        ).usesNumbering,
        isTrue,
      );
      expect(
        const RunningTextSpec(
          footer: TextBand(right: '{total} pages'),
        ).usesNumbering,
        isTrue,
      );
    });
  });

  group('Watermark', () {
    test('needs either words or an image', () {
      expect(const Watermark().isUsable, isFalse);
      expect(const Watermark(text: '  ').isUsable, isFalse);
      expect(const Watermark(text: 'DRAFT').isUsable, isTrue);
      expect(const Watermark(imagePath: '/logo.png').isUsable, isTrue);
    });

    test('an image mark wins over leftover text', () {
      const Watermark mark = Watermark(text: 'DRAFT', imagePath: '/logo.png');
      expect(mark.isImage, isTrue);
    });

    test('clearing the image goes back to text', () {
      const Watermark mark = Watermark(text: 'DRAFT', imagePath: '/logo.png');
      expect(mark.copyWith(clearImage: true).isImage, isFalse);
    });

    test('describes itself for the action bar', () {
      const Watermark mark = Watermark(text: 'DRAFT', opacity: 0.3);
      expect(mark.describe(), contains('DRAFT'));
      expect(mark.describe(), contains('30% opacity'));
      expect(mark.describe(), contains('centre'));
    });
  });
}
