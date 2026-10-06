import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// How much a compression pass is allowed to change the document.
///
/// The levels split across a line that matters more than the numbers on either
/// side of it: [lossless] rewrites the file's *structure* and leaves every page
/// exactly as it was, while the other three replace each page with a picture of
/// itself. The first can never make a document worse and rarely makes it much
/// smaller. The others routinely take a 40 MB scan to 3 MB and cost the user
/// every piece of selectable text in it.
///
/// So the screen names the mechanism rather than only the strength. "Strong"
/// with no explanation invites someone to compress a contract they will later
/// need to search.
enum CompressionLevel {
  lossless(
    'Lossless',
    'Rewrites the file without touching a page. Text stays text, links stay '
        'links, and nothing can look worse.',
    'Usually 5–25% smaller. Much more on a document that has been edited and '
        'saved many times.',
    dpi: 0,
    jpegQuality: 0,
  ),
  balanced(
    'Balanced',
    'Every page becomes an image at 150 dpi. Sharp enough to print, and the '
        'text stops being text.',
    'Usually 40–70% smaller on a scan. A text document will barely move.',
    dpi: 150,
    jpegQuality: 78,
  ),
  strong(
    'Strong',
    'Pages become images at 120 dpi — comfortable on screen, coarse in print.',
    'Usually 60–80% smaller on a scan.',
    dpi: 120,
    jpegQuality: 58,
  ),
  smallest(
    'Smallest',
    'Pages become images at 96 dpi. For sending something that only has to be '
        'read on a phone.',
    'Usually 75–90% smaller on a scan. Fine print will not survive.',
    dpi: 96,
    jpegQuality: 42,
  );

  const CompressionLevel(
    this.label,
    this.detail,
    this.expectation, {
    required this.dpi,
    required this.jpegQuality,
  });

  final String label;

  /// What this level does, in mechanism terms.
  final String detail;

  /// What it typically achieves. Hedged on purpose — the honest answer depends
  /// entirely on what is inside the document, and a precise-looking promise
  /// here would be wrong more often than right.
  final String expectation;

  /// Render resolution for the lossy path. Zero for [lossless], which renders
  /// nothing.
  final int dpi;

  /// JPEG quality for the re-encoded pages, 0–100. Zero for [lossless].
  final int jpegQuality;

  /// True when pages are rebuilt from pixels, and text, annotations, links and
  /// outlines therefore do not survive.
  bool get isLossy => dpi > 0;
}

/// A compression request: how hard to try, and what may be discarded.
@immutable
class CompressionSettings extends Equatable {
  const CompressionSettings({
    this.level = CompressionLevel.balanced,
    this.greyscale = false,
    this.stripMetadata = false,
  });

  static const CompressionSettings lossless = CompressionSettings(
    level: CompressionLevel.lossless,
  );

  final CompressionLevel level;

  /// Discards colour on the re-encoded pages. Meaningless on the lossless path,
  /// which never touches a pixel — [isGreyscaleApplied] is what the engine and
  /// the summary both read, so the two cannot disagree.
  final bool greyscale;

  /// Clears title, author, subject and keywords.
  ///
  /// Almost never a meaningful saving — these are a few hundred bytes. It is
  /// here because someone compressing a document to send it out often wants
  /// their name off it too, and making them run a second tool for that is a
  /// worse answer than a checkbox.
  final bool stripMetadata;

  bool get isLossy => level.isLossy;

  bool get isGreyscaleApplied => greyscale && level.isLossy;

  CompressionSettings copyWith({
    CompressionLevel? level,
    bool? greyscale,
    bool? stripMetadata,
  }) => CompressionSettings(
    level: level ?? this.level,
    greyscale: greyscale ?? this.greyscale,
    stripMetadata: stripMetadata ?? this.stripMetadata,
  );

  /// One line for the action bar.
  String describe() => <String>[
    level.label,
    if (level.isLossy) '${level.dpi} dpi',
    if (isGreyscaleApplied) 'greyscale',
    if (stripMetadata) 'metadata removed',
  ].join(' · ');

  @override
  List<Object?> get props => <Object?>[level, greyscale, stripMetadata];
}

/// The size change a finished compression achieved.
///
/// A value rather than two loose ints because every place that reports a result
/// — the action bar, the result sheet, the batch summary — needs the same three
/// derived readings, and computing "percent smaller" from the wrong end is an
/// easy and embarrassing mistake to make twice.
@immutable
class CompressionResult extends Equatable {
  const CompressionResult({
    required this.beforeBytes,
    required this.afterBytes,
  });

  final int beforeBytes;
  final int afterBytes;

  int get savedBytes => beforeBytes - afterBytes;

  /// 0.0–1.0 of the original that was removed. Negative when the output grew,
  /// which is exactly the case a caller must not round away.
  double get savedFraction => beforeBytes <= 0 ? 0 : savedBytes / beforeBytes;

  /// True when the result is worth keeping at all.
  ///
  /// One percent is the threshold because below it the user paid for a rebuild
  /// — losing their text, on the lossy path — in exchange for nothing they can
  /// measure.
  bool get isWorthKeeping => savedFraction > 0.01;

  @override
  List<Object?> get props => <Object?>[beforeBytes, afterBytes];
}
