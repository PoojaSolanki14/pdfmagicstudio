import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Where on the page something sits, in the nine positions a page has.
///
/// Expressed as an anchor rather than coordinates because every tool in this
/// group asks the same question — "which corner?" — and answering it with two
/// fractions would put the same nine-way decision in three screens with three
/// chances to get the arithmetic wrong.
enum OverlayAnchor {
  topLeft('Top left', -1, -1),
  topCentre('Top centre', 0, -1),
  topRight('Top right', 1, -1),
  middleLeft('Middle left', -1, 0),
  centre('Centre', 0, 0),
  middleRight('Middle right', 1, 0),
  bottomLeft('Bottom left', -1, 1),
  bottomCentre('Bottom centre', 0, 1),
  bottomRight('Bottom right', 1, 1);

  const OverlayAnchor(this.label, this.horizontal, this.vertical);

  final String label;

  /// -1 left, 0 centre, 1 right.
  final int horizontal;

  /// -1 top, 0 middle, 1 bottom.
  final int vertical;

  bool get isTop => vertical < 0;

  bool get isBottom => vertical > 0;

  /// The rectangle a box of [size] occupies on a page of [page], inset from the
  /// edges by [margin] on every side.
  ///
  /// Coordinates are the page *as displayed*, origin top left. Pure, so the
  /// preview and the engine can both call it and cannot drift apart.
  Rect place(Size page, Size size, double margin) {
    final double left = switch (horizontal) {
      < 0 => margin,
      0 => (page.width - size.width) / 2,
      _ => page.width - size.width - margin,
    };
    final double top = switch (vertical) {
      < 0 => margin,
      0 => (page.height - size.height) / 2,
      _ => page.height - size.height - margin,
    };
    return Rect.fromLTWH(left, top, size.width, size.height);
  }
}

/// How a page number reads.
enum PageNumberStyle {
  arabic('1, 2, 3'),
  romanLower('i, ii, iii'),
  romanUpper('I, II, III'),
  letterUpper('A, B, C');

  const PageNumberStyle(this.label);

  final String label;

  /// Renders [number] in this style. Numbers below one have no representation
  /// in any of these systems, so they fall back to the digits.
  String format(int number) {
    if (number < 1) return '$number';
    return switch (this) {
      PageNumberStyle.arabic => '$number',
      PageNumberStyle.romanLower => _roman(number).toLowerCase(),
      PageNumberStyle.romanUpper => _roman(number),
      PageNumberStyle.letterUpper => _letters(number),
    };
  }

  /// Roman numerals, subtractive form, capped at 3999 — the largest number the
  /// classical notation expresses without overbars. A document with 4000
  /// numbered pages gets digits, which is the only honest fallback.
  static String _roman(int number) {
    if (number > 3999) return '$number';

    const List<(int, String)> table = <(int, String)>[
      (1000, 'M'),
      (900, 'CM'),
      (500, 'D'),
      (400, 'CD'),
      (100, 'C'),
      (90, 'XC'),
      (50, 'L'),
      (40, 'XL'),
      (10, 'X'),
      (9, 'IX'),
      (5, 'V'),
      (4, 'IV'),
      (1, 'I'),
    ];

    final StringBuffer buffer = StringBuffer();
    int remaining = number;
    for (final (int value, String numeral) in table) {
      while (remaining >= value) {
        buffer.write(numeral);
        remaining -= value;
      }
    }
    return buffer.toString();
  }

  /// A, B … Z, AA, AB — spreadsheet column lettering, which is what people
  /// expect and is not the same as base-26.
  static String _letters(int number) {
    final StringBuffer buffer = StringBuffer();
    int remaining = number;
    while (remaining > 0) {
      final int index = (remaining - 1) % 26;
      buffer.write(String.fromCharCode(65 + index));
      remaining = (remaining - 1) ~/ 26;
    }
    return String.fromCharCodes(buffer.toString().codeUnits.reversed);
  }
}

/// The placeholders running text understands.
///
/// Two are resolved per page by the engine, because only it is counting;
/// the rest are resolved once by the repository, because only it knows what the
/// document is called and what day it is. Splitting them this way keeps the
/// isolate free of both a clock and a locale.
abstract final class OverlayToken {
  /// The page's own number, in the chosen [PageNumberStyle].
  static const String page = '{n}';

  /// How many pages the document has.
  static const String total = '{total}';

  static const String date = '{date}';
  static const String title = '{title}';
  static const String fileName = '{name}';

  /// Everything a user may type, for the hint chips on the screens.
  static const List<String> all = <String>[page, total, date, title, fileName];

  /// What `{date}` becomes. Day-first, which is what most of the world reads
  /// and what a document dated 03/04 should not be ambiguous about — so it
  /// lives here, used by both the repository and the preview, rather than being
  /// formatted twice and drifting.
  static String formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// Substitutes the tokens that do not depend on which page is being drawn.
  static String resolveStatic(
    String text, {
    required String date,
    required String title,
    required String fileName,
  }) => text
      .replaceAll(OverlayToken.date, date)
      .replaceAll(OverlayToken.title, title)
      .replaceAll(OverlayToken.fileName, fileName);

  /// Substitutes the per-page tokens. Called once per page by the engine.
  static String resolvePage(
    String text, {
    required int number,
    required int total,
    required PageNumberStyle style,
  }) => text
      .replaceAll(OverlayToken.page, style.format(number))
      .replaceAll(OverlayToken.total, style.format(total));
}

/// Three slots along one edge of the page.
///
/// Left, centre and right rather than a single string with alignment: a header
/// carrying a title on the left and a page number on the right is the common
/// case, and expressing it as one string would need tab stops the PDF text
/// writer does not have.
@immutable
class TextBand extends Equatable {
  const TextBand({this.left = '', this.centre = '', this.right = ''});

  static const TextBand empty = TextBand();

  /// A band with [text] in one slot, which is what the page-number tool builds.
  factory TextBand.at(OverlayAnchor anchor, String text) {
    final int position = anchor.horizontal;
    if (position < 0) return TextBand(left: text);
    if (position == 0) return TextBand(centre: text);
    return TextBand(right: text);
  }

  final String left;
  final String centre;
  final String right;

  bool get isEmpty =>
      left.trim().isEmpty && centre.trim().isEmpty && right.trim().isEmpty;

  bool get isNotEmpty => !isEmpty;

  TextBand copyWith({String? left, String? centre, String? right}) => TextBand(
    left: left ?? this.left,
    centre: centre ?? this.centre,
    right: right ?? this.right,
  );

  /// The slots in reading order, paired with the horizontal position each one
  /// occupies. Lets the engine and the preview iterate the same way.
  List<(int, String)> get slots => <(int, String)>[
    (-1, left),
    (0, centre),
    (1, right),
  ].where(((int, String) slot) => slot.$2.trim().isNotEmpty).toList();

  @override
  List<Object?> get props => <Object?>[left, centre, right];
}

/// How pages are counted for the `{n}` token.
@immutable
class PageNumbering extends Equatable {
  const PageNumbering({
    this.style = PageNumberStyle.arabic,
    this.startAt = 1,
    this.firstNumberedPage = 1,
  });

  static const PageNumbering standard = PageNumbering();

  final PageNumberStyle style;

  /// What the first numbered page is called. A chapter continuing from another
  /// document starts at 47, not at 1.
  final int startAt;

  /// One-based page where numbering begins. Everything before it is drawn
  /// without a number — a title page usually is.
  final int firstNumberedPage;

  /// The number shown on the one-based [page], or null when that page is
  /// before numbering starts.
  int? numberFor(int page) {
    if (page < firstNumberedPage) return null;
    return startAt + (page - firstNumberedPage);
  }

  PageNumbering copyWith({
    PageNumberStyle? style,
    int? startAt,
    int? firstNumberedPage,
  }) => PageNumbering(
    style: style ?? this.style,
    startAt: startAt ?? this.startAt,
    firstNumberedPage: firstNumberedPage ?? this.firstNumberedPage,
  );

  @override
  List<Object?> get props => <Object?>[style, startAt, firstNumberedPage];
}

/// Text or an image stamped across the page — the watermark tool's subject.
///
/// Sizes are fractions of the page rather than points, for the same reason
/// [CropInsets] uses fractions: the same watermark has to look right on an A4
/// report and on a Letter scan, and the preview it was positioned on is
/// measured in neither.
@immutable
class Watermark extends Equatable {
  const Watermark({
    this.text = '',
    this.imagePath,
    this.colour = 0xFF9E9E9E,
    this.opacity = 0.25,
    this.rotationDegrees = -45,
    this.sizeFraction = 0.7,
    this.anchor = OverlayAnchor.centre,
    this.isBold = true,
    this.isItalic = false,
  });

  /// The stamp's words. Ignored when [imagePath] is set — a watermark is one
  /// thing or the other, and offering both at once would need a layout rule
  /// nobody would be able to predict.
  final String text;

  /// A PNG or JPEG on disk, used instead of [text] when present.
  final String? imagePath;

  /// ARGB. The alpha channel is ignored; [opacity] is what makes it see-through,
  /// because a translucent brush and a transparency group behave differently
  /// where strokes overlap.
  final int colour;

  /// 0–1. Below about 0.08 the mark is invisible on a printed page.
  final double opacity;

  /// Clockwise, as seen on the page. -45 is the diagonal everyone draws.
  final double rotationDegrees;

  /// Fraction of the page's *width* the mark spans.
  final double sizeFraction;

  final OverlayAnchor anchor;
  final bool isBold;
  final bool isItalic;

  bool get isImage => (imagePath ?? '').isNotEmpty;

  bool get isUsable => isImage || text.trim().isNotEmpty;

  Watermark copyWith({
    String? text,
    String? imagePath,
    bool clearImage = false,
    int? colour,
    double? opacity,
    double? rotationDegrees,
    double? sizeFraction,
    OverlayAnchor? anchor,
    bool? isBold,
    bool? isItalic,
  }) => Watermark(
    text: text ?? this.text,
    imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    colour: colour ?? this.colour,
    opacity: opacity ?? this.opacity,
    rotationDegrees: rotationDegrees ?? this.rotationDegrees,
    sizeFraction: sizeFraction ?? this.sizeFraction,
    anchor: anchor ?? this.anchor,
    isBold: isBold ?? this.isBold,
    isItalic: isItalic ?? this.isItalic,
  );

  /// One line for the action bar.
  String describe() {
    final String what = isImage ? 'Image' : '“${text.trim()}”';
    return '$what · ${anchor.label.toLowerCase()} · '
        '${(opacity * 100).round()}% opacity';
  }

  @override
  List<Object?> get props => <Object?>[
    text,
    imagePath,
    colour,
    opacity,
    rotationDegrees,
    sizeFraction,
    anchor,
    isBold,
    isItalic,
  ];
}

/// Running text along the top and bottom edges.
///
/// The page-number tool and the header-and-footer tool both produce one of
/// these. Page numbers are running text whose slot happens to hold `{n}` — so
/// they share an engine path, a token resolver and a set of tests, and a fix to
/// how text is fitted into a slot fixes both.
@immutable
class RunningTextSpec extends Equatable {
  const RunningTextSpec({
    this.header = TextBand.empty,
    this.footer = TextBand.empty,
    this.numbering = PageNumbering.standard,
    this.colour = 0xFF424242,
    this.fontFraction = 0.014,
    this.marginFraction = 0.04,
    this.isBold = false,
    this.isItalic = false,
  });

  final TextBand header;
  final TextBand footer;
  final PageNumbering numbering;

  /// ARGB, alpha honoured.
  final int colour;

  /// Fraction of the page height. 0.014 is roughly 10pt on A4.
  final double fontFraction;

  /// Distance from the page edge, as a fraction of the *shorter* side, so a
  /// landscape page does not get a header pushed into the middle of it.
  final double marginFraction;

  final bool isBold;
  final bool isItalic;

  bool get isUsable => header.isNotEmpty || footer.isNotEmpty;

  /// True when anything here needs to know a page's number.
  bool get usesNumbering =>
      <String>[
        header.left,
        header.centre,
        header.right,
        footer.left,
        footer.centre,
        footer.right,
      ].any(
        (String slot) =>
            slot.contains(OverlayToken.page) ||
            slot.contains(OverlayToken.total),
      );

  RunningTextSpec copyWith({
    TextBand? header,
    TextBand? footer,
    PageNumbering? numbering,
    int? colour,
    double? fontFraction,
    double? marginFraction,
    bool? isBold,
    bool? isItalic,
  }) => RunningTextSpec(
    header: header ?? this.header,
    footer: footer ?? this.footer,
    numbering: numbering ?? this.numbering,
    colour: colour ?? this.colour,
    fontFraction: fontFraction ?? this.fontFraction,
    marginFraction: marginFraction ?? this.marginFraction,
    isBold: isBold ?? this.isBold,
    isItalic: isItalic ?? this.isItalic,
  );

  @override
  List<Object?> get props => <Object?>[
    header,
    footer,
    numbering,
    colour,
    fontFraction,
    marginFraction,
    isBold,
    isItalic,
  ];
}
