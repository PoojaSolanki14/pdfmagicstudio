import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../database/entities/ocr_result_entity.dart';

/// The writing systems ML Kit ships a model for.
///
/// One recogniser handles one script family, so this is a choice the user has
/// to make rather than something that can be detected — running the Latin model
/// over Devanagari returns confident nonsense rather than nothing, which is the
/// worst possible failure mode and the reason this is surfaced in the UI.
enum OcrScript {
  latin('Latin', 'English, European languages, Vietnamese'),
  chinese('Chinese', 'Simplified and Traditional'),
  devanagari('Devanagari', 'Hindi, Marathi, Nepali, Sanskrit'),
  japanese('Japanese', 'Kanji, Hiragana, Katakana'),
  korean('Korean', 'Hangul');

  const OcrScript(this.label, this.description);

  final String label;
  final String description;

  /// True when the script can be written into a PDF text layer using the
  /// standard PDF fonts. Everything else needs an embedded font, which the
  /// searchable-copy step does not yet do.
  bool get hasStandardPdfFont => this == latin;
}

/// One recognised block of text and where it sits on the page.
@immutable
class OcrBlock extends Equatable {
  const OcrBlock({
    required this.text,
    required this.pageIndex,
    required this.bounds,
    this.confidence = 0,
    this.languages = const <String>[],
  });

  /// Rebuilds from a stored row.
  factory OcrBlock.fromEmbed(OcrBlockEmbed embed) => OcrBlock(
    text: embed.text,
    pageIndex: embed.pageIndex,
    bounds: Rect.fromLTWH(embed.left, embed.top, embed.width, embed.height),
    confidence: embed.confidence,
  );

  final String text;
  final int pageIndex;

  /// Normalised 0–1 against the page, with the origin at the top left.
  ///
  /// Normalised because the geometry has to outlive the raster it came from:
  /// the block was found in a 1700px-wide bitmap, and it will be drawn over a
  /// 595pt-wide page and highlighted in a viewer at whatever zoom the user
  /// picks. Storing pixels would tie the result to one render.
  final Rect bounds;

  final double confidence;
  final List<String> languages;

  bool get isEmpty => text.trim().isEmpty;

  OcrBlockEmbed toEmbed() => OcrBlockEmbed(
    text: text,
    pageIndex: pageIndex,
    left: bounds.left,
    top: bounds.top,
    width: bounds.width,
    height: bounds.height,
    confidence: confidence,
  );

  @override
  List<Object?> get props => <Object?>[text, pageIndex, bounds, confidence];
}

/// Everything recognised in one document.
@immutable
class OcrResult extends Equatable {
  const OcrResult({
    required this.fileId,
    required this.sourceHash,
    required this.blocks,
    required this.pageCount,
    required this.recognisedAt,
    this.languages = const <String>[],
    this.isEmbeddedInPdf = false,
  });

  factory OcrResult.fromEntity(OcrResultEntity entity) => OcrResult(
    fileId: entity.fileId,
    sourceHash: entity.sourceHash,
    blocks: List<OcrBlock>.unmodifiable(entity.blocks.map(OcrBlock.fromEmbed)),
    pageCount: entity.pageCount,
    recognisedAt: entity.recognisedAt,
    languages: List<String>.unmodifiable(entity.languages),
    isEmbeddedInPdf: entity.isEmbeddedInPdf,
  );

  final int fileId;

  /// The document's content fingerprint when recognition ran. A result whose
  /// hash no longer matches the file describes a document that has since been
  /// edited, and is re-run rather than shown.
  final String sourceHash;

  final List<OcrBlock> blocks;
  final int pageCount;
  final DateTime recognisedAt;
  final List<String> languages;

  /// True once a searchable copy has been written from this result.
  final bool isEmbeddedInPdf;

  bool get isEmpty => blocks.every((OcrBlock b) => b.isEmpty);

  int get wordCount =>
      fullText.split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).length;

  int get characterCount => fullText.length;

  /// Blocks in reading order, joined. Reading order here means page order then
  /// top-to-bottom, which is what ML Kit already returns within a page.
  String get fullText => blocks
      .where((OcrBlock b) => !b.isEmpty)
      .map((OcrBlock b) => b.text)
      .join('\n');

  /// Mean confidence across blocks that reported one.
  ///
  /// ML Kit omits confidence on some scripts, so blocks without it are excluded
  /// rather than counted as zero — averaging in zeros would report every
  /// Chinese document as unreliable.
  double get averageConfidence {
    final Iterable<double> scored = blocks
        .map((OcrBlock b) => b.confidence)
        .where((double c) => c > 0);
    if (scored.isEmpty) return 0;
    return scored.reduce((double a, double b) => a + b) / scored.length;
  }

  /// True when the result is worth warning the user about.
  bool get isLowConfidence {
    final double mean = averageConfidence;
    return mean > 0 && mean < 0.6;
  }

  List<OcrBlock> blocksOnPage(int pageIndex) => blocks
      .where((OcrBlock b) => b.pageIndex == pageIndex)
      .toList(growable: false);

  OcrResult copyWith({bool? isEmbeddedInPdf}) => OcrResult(
    fileId: fileId,
    sourceHash: sourceHash,
    blocks: blocks,
    pageCount: pageCount,
    recognisedAt: recognisedAt,
    languages: languages,
    isEmbeddedInPdf: isEmbeddedInPdf ?? this.isEmbeddedInPdf,
  );

  OcrResultEntity toEntity() => OcrResultEntity()
    ..fileId = fileId
    ..sourceHash = sourceHash
    ..fullText = fullText
    ..languages = List<String>.of(languages)
    ..blocks = blocks.map((OcrBlock b) => b.toEmbed()).toList()
    ..pageCount = pageCount
    ..averageConfidence = averageConfidence
    ..recognisedAt = recognisedAt
    ..isEmbeddedInPdf = isEmbeddedInPdf;

  @override
  List<Object?> get props => <Object?>[
    fileId,
    sourceHash,
    blocks,
    pageCount,
    isEmbeddedInPdf,
  ];
}
