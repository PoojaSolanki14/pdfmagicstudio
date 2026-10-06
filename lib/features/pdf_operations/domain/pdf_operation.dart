import 'dart:io';
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'page_selection.dart';

/// A source document handed to an operation.
///
/// Carries the page count alongside the file because every operation needs it
/// to validate a selection, and re-parsing a 200-page PDF just to count pages
/// is exactly the kind of hidden cost that makes a tool feel slow. The count
/// comes from the library record, which already has it.
@immutable
class SourceDocument extends Equatable {
  const SourceDocument({
    required this.file,
    required this.displayName,
    required this.pageCount,
    this.libraryFileId,
    this.sizeBytes = 0,
    this.password,
  });

  final File file;

  /// Name without the extension, used to derive the output name.
  final String displayName;

  final int pageCount;

  /// The library row this came from, when it came from one. Null for a file
  /// picked straight off the device and not yet catalogued.
  final int? libraryFileId;

  final int sizeBytes;

  /// Supplied when the document is encrypted and the user has unlocked it.
  final String? password;

  String get path => file.path;

  @override
  List<Object?> get props => <Object?>[
    file.path,
    displayName,
    pageCount,
    libraryFileId,
  ];
}

/// How a document is divided by the split tool.
///
/// A sealed hierarchy rather than an enum plus loose parameters, so the
/// combination "every N pages, but also these explicit ranges" cannot be
/// constructed — it has no meaning, and allowing it would push the validation
/// into the engine where it does not belong.
@immutable
sealed class SplitMode extends Equatable {
  const SplitMode();

  /// Resolves this mode into the concrete page ranges of the output files.
  ///
  /// Pure and total: an unusable configuration yields an empty list rather than
  /// throwing, and the caller decides whether that is an error.
  List<PageSelection> resolve(int pageCount);

  @override
  List<Object?> get props => <Object?>[];
}

/// Fixed-size chunks: 1–10, 11–20, and so on.
final class SplitEveryNPages extends SplitMode {
  const SplitEveryNPages(this.size);

  final int size;

  @override
  List<PageSelection> resolve(int pageCount) {
    if (size < 1 || pageCount < 1) return const <PageSelection>[];
    return <PageSelection>[
      for (int start = 1; start <= pageCount; start += size)
        PageSelection(<PageSpan>[
          PageSpan(start, (start + size - 1).clamp(start, pageCount)),
        ]),
    ];
  }

  @override
  List<Object?> get props => <Object?>[size];
}

/// Cuts before each selected page: splitting a 10-page document at 4 and 8
/// yields 1–3, 4–7 and 8–10.
final class SplitBeforePages extends SplitMode {
  const SplitBeforePages(this.breakPoints);

  final PageSelection breakPoints;

  @override
  List<PageSelection> resolve(int pageCount) {
    if (pageCount < 1) return const <PageSelection>[];

    // Page 1 is not a cut — the document already starts there.
    final List<int> cuts =
        breakPoints
            .clampTo(pageCount)
            .toPages()
            .where((int p) => p > 1)
            .toList()
          ..sort();

    if (cuts.isEmpty) {
      return <PageSelection>[PageSelection.everyPageOf(pageCount)];
    }

    final List<PageSelection> parts = <PageSelection>[];
    int start = 1;
    for (final int cut in cuts) {
      parts.add(PageSelection(<PageSpan>[PageSpan(start, cut - 1)]));
      start = cut;
    }
    parts.add(PageSelection(<PageSpan>[PageSpan(start, pageCount)]));
    return parts;
  }

  @override
  List<Object?> get props => <Object?>[breakPoints];
}

/// One output file per explicitly typed range.
///
/// The only mode where outputs may overlap or omit pages, which is the point:
/// "give me 1–3 and 7–9 as separate files" is a real request.
final class SplitByRanges extends SplitMode {
  const SplitByRanges(this.ranges);

  final List<PageSelection> ranges;

  @override
  List<PageSelection> resolve(int pageCount) => ranges
      .map((PageSelection r) => r.clampTo(pageCount))
      .where((PageSelection r) => r.isNotEmpty)
      .toList(growable: false);

  @override
  List<Object?> get props => <Object?>[ranges];
}

/// Every page becomes its own document.
final class SplitIntoSinglePages extends SplitMode {
  const SplitIntoSinglePages();

  @override
  List<PageSelection> resolve(int pageCount) => <PageSelection>[
    for (int page = 1; page <= pageCount; page++)
      PageSelection(<PageSpan>[PageSpan.single(page)]),
  ];
}

/// A crop rectangle expressed as fractions of the page.
///
/// Fractions rather than points because the same crop has to apply to pages of
/// differing sizes — a document whose first page is A4 and whose scans are
/// Letter — and because the UI drags handles over a preview whose pixel size
/// has nothing to do with the page's point size.
@immutable
class CropInsets extends Equatable {
  const CropInsets({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  static const CropInsets none = CropInsets();

  /// Fraction of the page width removed from the left edge, 0.0–1.0.
  final double left;

  /// Fraction of the page height removed from the top edge.
  final double top;

  final double right;
  final double bottom;

  bool get isEmpty => left == 0 && top == 0 && right == 0 && bottom == 0;

  /// The fraction of the original width that survives.
  double get widthFraction => 1 - left - right;

  double get heightFraction => 1 - top - bottom;

  /// A crop that would leave nothing, or invert the page, is not applicable.
  bool get isValid =>
      left >= 0 &&
      top >= 0 &&
      right >= 0 &&
      bottom >= 0 &&
      widthFraction > 0.05 &&
      heightFraction > 0.05;

  CropInsets copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
  }) => CropInsets(
    left: left ?? this.left,
    top: top ?? this.top,
    right: right ?? this.right,
    bottom: bottom ?? this.bottom,
  );

  /// Percentage summary for the UI: `"L 5% · T 8% · R 5% · B 8%"`.
  String describe() {
    String pct(double v) => '${(v * 100).round()}%';
    return 'L ${pct(left)} · T ${pct(top)} · R ${pct(right)} · B ${pct(bottom)}';
  }

  @override
  List<Object?> get props => <Object?>[left, top, right, bottom];
}

/// One line of text to place invisibly over a page.
///
/// The hand-off point between recognition and PDF writing. OCR knows nothing
/// about PDF internals and the engine knows nothing about ML Kit; both know
/// what a line of text at a rectangle is. Keeping this in the operations domain
/// — rather than having the engine import the OCR feature — is what stops the
/// dependency pointing the wrong way.
@immutable
class TextLayerLine extends Equatable {
  const TextLayerLine({
    required this.text,
    required this.pageIndex,
    required this.bounds,
  });

  final String text;

  /// Zero-based page in the document being written.
  final int pageIndex;

  /// Normalised 0–1 against the page as a reader sees it, origin top left.
  final Rect bounds;

  bool get isUsable => text.trim().isNotEmpty && bounds.width > 0;

  @override
  List<Object?> get props => <Object?>[text, pageIndex, bounds];
}

/// What a [StampMark] paints.
enum StampMarkKind { ink, line, arrow, rectangle, ellipse, text, image }

/// One mark to paint permanently onto a page.
///
/// The operations layer's own vocabulary for a drawn mark, so the annotations
/// feature can describe what it wants without the engine importing it — the
/// same arrangement as [TextLayerLine] between OCR and the text writer.
@immutable
class StampMark extends Equatable {
  const StampMark({
    required this.kind,
    required this.pageIndex,
    required this.colour,
    this.points = const <Offset>[],
    this.rect = Rect.zero,
    this.strokeWidth = 0.004,
    this.fillColour,
    this.text = '',
    this.fontSize = 0.02,
    this.isBold = false,
    this.isItalic = false,
    this.imagePath,
  });

  final StampMarkKind kind;
  final int pageIndex;

  /// ARGB, alpha included — a highlighter stroke depends on it.
  final int colour;

  /// Normalised 0–1 against the page as displayed: an ink path, or the two
  /// drag points of a shape.
  final List<Offset> points;

  /// Normalised bounds, for text and images.
  final Rect rect;

  /// Fraction of the page width, so a stroke keeps its weight on any page size.
  final double strokeWidth;

  final int? fillColour;
  final String text;

  /// Fraction of the page height.
  final double fontSize;

  final bool isBold;
  final bool isItalic;

  /// PNG on disk, for an image mark.
  final String? imagePath;

  /// False for marks that would paint nothing — an empty stroke, blank text,
  /// a zero-area shape. Filtered at the boundary so the engine's loop can
  /// assume every mark is worth drawing.
  bool get isUsable => switch (kind) {
    StampMarkKind.ink => points.isNotEmpty,
    StampMarkKind.line || StampMarkKind.arrow => points.length >= 2,
    StampMarkKind.rectangle || StampMarkKind.ellipse =>
      points.length >= 2 && (points.first - points.last).distance > 0.001,
    StampMarkKind.text => text.trim().isNotEmpty && rect.width > 0,
    StampMarkKind.image => (imagePath ?? '').isNotEmpty && rect.width > 0,
  };

  @override
  List<Object?> get props => <Object?>[
    kind,
    pageIndex,
    colour,
    points,
    rect,
    strokeWidth,
    fillColour,
    text,
    fontSize,
    isBold,
    isItalic,
    imagePath,
  ];
}

/// What an operation produced.
@immutable
class OperationOutput extends Equatable {
  const OperationOutput({
    required this.files,
    required this.toolId,
    this.pageCount,
    this.sourceBytes = 0,
    this.note,
  });

  /// The files written, in the order they should be presented.
  final List<File> files;

  /// The tool that made them, recorded on the library row.
  final String toolId;

  /// Pages in the output, when a single document was produced.
  final int? pageCount;

  /// Total size of the inputs, so a tool can report the change.
  final int sourceBytes;

  /// Something about this result the user needs to be told, beyond the fact
  /// that it worked — repair reporting the pages it could not recover.
  ///
  /// Composed by the repository rather than the engine: an isolate returns
  /// typed outcomes, and prose that ends up in front of a user belongs on the
  /// side of the boundary that already owns the failure messages.
  final String? note;

  bool get isSingle => files.length == 1;

  int get outputBytes => files.fold(
    0,
    (int sum, File f) => sum + (f.existsSync() ? f.lengthSync() : 0),
  );

  @override
  List<Object?> get props => <Object?>[
    files.map((File f) => f.path).toList(),
    toolId,
    pageCount,
  ];
}
