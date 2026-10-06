import 'package:isar_community/isar.dart';

part 'ocr_result_entity.g.dart';

/// One recognised text block, with the page and normalised rectangle it came
/// from so the viewer can highlight the source region.
@embedded
class OcrBlockEmbed {
  OcrBlockEmbed({
    this.text = '',
    this.pageIndex = 0,
    this.left = 0,
    this.top = 0,
    this.width = 0,
    this.height = 0,
    this.confidence = 0,
  });

  String text;
  int pageIndex;

  /// Normalised 0–1 coordinates, so a stored result stays valid at any zoom or
  /// render resolution.
  double left;
  double top;
  double width;
  double height;

  double confidence;
}

/// The outcome of running OCR over a document.
///
/// Kept separate from `LibraryFileEntity` because the full text of a scanned
/// book can be megabytes, and the library list must stay cheap to query.
@collection
class OcrResultEntity {
  Id id = Isar.autoIncrement;

  /// `LibraryFileEntity.id` this result belongs to.
  @Index()
  late int fileId;

  /// Content fingerprint at the time OCR ran. If the file changes, the stored
  /// result is stale and is re-run rather than shown.
  @Index(type: IndexType.hash)
  late String sourceHash;

  /// Full recognised text, newline-separated by block.
  late String fullText;

  /// BCP-47 codes of the scripts recognised, e.g. `en`, `hi`.
  List<String> languages = <String>[];

  List<OcrBlockEmbed> blocks = <OcrBlockEmbed>[];

  late int pageCount;

  /// Mean block confidence, 0–1. Low values drive the "results may be
  /// inaccurate" hint in the UI.
  double averageConfidence = 0;

  @Index()
  late DateTime recognisedAt;

  /// True once the recognised text has been written back into the PDF as an
  /// invisible layer, making the document searchable in other readers too.
  bool isEmbeddedInPdf = false;
}
