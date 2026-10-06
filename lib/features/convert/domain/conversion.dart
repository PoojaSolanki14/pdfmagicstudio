import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// The raster format an exported page is written in.
///
/// Two formats rather than five, and the choice is a real one rather than a
/// preference: JPEG is a fraction of the size on anything photographic and
/// cannot represent a transparent pixel, PNG is exact and several times larger.
/// A scan wants the first; a page of line art someone is about to composite
/// wants the second.
enum ImageFormat {
  jpg(
    'JPEG',
    'jpg',
    'Much smaller. Fine for scans and photographs, and slightly soft on sharp '
        'text and thin lines.',
  ),
  png(
    'PNG',
    'png',
    'Exact — every pixel is the render. Several times larger, and the right '
        'choice when the page is diagrams, line art or screenshots.',
  );

  const ImageFormat(this.label, this.extension, this.detail);

  final String label;

  /// Without the dot, as [FileSystemService.outputFile] and the library expect.
  final String extension;

  final String detail;

  bool get isLossy => this == ImageFormat.jpg;
}

/// Render resolution, named for what the result is *for*.
///
/// A dpi number alone does not tell anyone whether their page will be legible,
/// so each option says what it is good for and roughly how big an A4 page comes
/// out. The pixel figures are honest arithmetic — A4 is 8.27 × 11.7 inches — not
/// marketing.
enum ImageResolution {
  screen(96, 'Screen', 'About 790 × 1120 for A4. For viewing and sharing.'),
  standard(
    150,
    'Standard',
    'About 1240 × 1750 for A4. Reads well when zoomed, prints acceptably.',
  ),
  print(
    300,
    'Print',
    'About 2480 × 3500 for A4. Full print quality, and files to match.',
  );

  const ImageResolution(this.dpi, this.label, this.detail);

  final int dpi;
  final String label;
  final String detail;
}

/// What a PDF-to-image export should produce.
@immutable
class ImageExportSettings extends Equatable {
  const ImageExportSettings({
    this.format = ImageFormat.jpg,
    this.resolution = ImageResolution.standard,
    this.quality = 88,
    this.greyscale = false,
  });

  final ImageFormat format;
  final ImageResolution resolution;

  /// JPEG quality, 0–100. Ignored for PNG, which has no such dial —
  /// [isQualityApplied] is what the engine and the summary both read so the two
  /// cannot disagree about whether the number means anything.
  final int quality;

  final bool greyscale;

  bool get isQualityApplied => format.isLossy;

  int get effectiveQuality => quality.clamp(1, 100);

  ImageExportSettings copyWith({
    ImageFormat? format,
    ImageResolution? resolution,
    int? quality,
    bool? greyscale,
  }) => ImageExportSettings(
    format: format ?? this.format,
    resolution: resolution ?? this.resolution,
    quality: quality ?? this.quality,
    greyscale: greyscale ?? this.greyscale,
  );

  /// One line for the action bar.
  String describe() => <String>[
    format.label,
    '${resolution.dpi} dpi',
    if (isQualityApplied) 'quality $effectiveQuality',
    if (greyscale) 'greyscale',
  ].join(' · ');

  @override
  List<Object?> get props => <Object?>[format, resolution, quality, greyscale];
}

/// How extracted text is arranged in the file that is written.
///
/// The distinction is not cosmetic. Reading order gives paragraphs someone can
/// paste into an editor; preserved layout pads with spaces so a table still
/// looks like a table and is close to useless for prose. Neither is right for
/// both jobs, which is why this is a choice rather than a default.
enum TextLayoutMode {
  reading(
    'Reading order',
    'Lines in the order they are meant to be read. Best for prose, and what '
        'you want if the text is going into an editor.',
  ),
  visualLayout(
    'Keep the layout',
    'Pads with spaces so columns and tables keep their shape. Good for '
        'tabular pages, awkward for paragraphs.',
  );

  const TextLayoutMode(this.label, this.detail);

  final String label;
  final String detail;

  bool get isLayoutPreserved => this == TextLayoutMode.visualLayout;
}

/// What a PDF-to-text extraction should produce.
@immutable
class TextExtractionSettings extends Equatable {
  const TextExtractionSettings({
    this.mode = TextLayoutMode.reading,
    this.markPageBreaks = true,
  });

  final TextLayoutMode mode;

  /// Writes a `--- Page n ---` rule between pages.
  ///
  /// On by default because the single most common reason to pull text out of a
  /// PDF is to find something in it, and an answer with no page number sends
  /// the user back to the document to hunt for it.
  final bool markPageBreaks;

  TextExtractionSettings copyWith({
    TextLayoutMode? mode,
    bool? markPageBreaks,
  }) => TextExtractionSettings(
    mode: mode ?? this.mode,
    markPageBreaks: markPageBreaks ?? this.markPageBreaks,
  );

  @override
  List<Object?> get props => <Object?>[mode, markPageBreaks];
}

/// The paper a typeset text document is set on.
///
/// Deliberately not [PageLayout]: that one places an *image* on a page and its
/// `fitToImage` sizing has no meaning for flowing text. The two overlap in the
/// word "layout" and in nothing else, and sharing a type between them would mean
/// every screen having to explain which half of it applies.
@immutable
class TextToPdfSettings extends Equatable {
  const TextToPdfSettings({
    this.fontSize = 11,
    this.marginPoints = 54,
    this.isMonospaced = false,
  });

  /// Points. Clamped rather than free so a value that would put two words on a
  /// page cannot be typed.
  final double fontSize;

  /// Blank border on all four sides, in points. 54pt is three quarters of an
  /// inch — the margin a word processor would give you.
  final double marginPoints;

  /// Sets the text in Courier instead of Helvetica.
  ///
  /// Worth a switch because a plain-text file is very often something whose
  /// alignment carries meaning — a log, a config, source code, an ASCII table —
  /// and a proportional font destroys all of it.
  final bool isMonospaced;

  double get effectiveFontSize => fontSize.clamp(6.0, 32.0);

  double get effectiveMargin => marginPoints.clamp(0.0, 200.0);

  TextToPdfSettings copyWith({
    double? fontSize,
    double? marginPoints,
    bool? isMonospaced,
  }) => TextToPdfSettings(
    fontSize: fontSize ?? this.fontSize,
    marginPoints: marginPoints ?? this.marginPoints,
    isMonospaced: isMonospaced ?? this.isMonospaced,
  );

  String describe() => <String>[
    isMonospaced ? 'Courier' : 'Helvetica',
    '${effectiveFontSize.toStringAsFixed(0)}pt',
    '${effectiveMargin.toStringAsFixed(0)}pt margin',
  ].join(' · ');

  @override
  List<Object?> get props => <Object?>[fontSize, marginPoints, isMonospaced];
}

/// The source formats [TextToPdfSettings] can typeset, and what is lost.
///
/// All three arrive as text and leave as text. Formatting does not survive, and
/// the tool says so rather than producing a document whose bold headings have
/// quietly become the word "bold" in angle brackets.
enum TextSourceFormat {
  plain(<String>['txt', 'text', 'log', 'md', 'csv'], 'Plain text'),
  html(<String>['html', 'htm'], 'HTML'),
  rtf(<String>['rtf'], 'RTF');

  const TextSourceFormat(this.extensions, this.label);

  final List<String> extensions;
  final String label;

  /// True where the input carries formatting this tool discards.
  bool get losesFormatting => this != TextSourceFormat.plain;

  /// Resolves a file extension, with or without its dot.
  ///
  /// Returns null for anything unrecognised, so the caller decides whether to
  /// refuse or to guess — refusing is what the screen does.
  static TextSourceFormat? forExtension(String extension) {
    final String normalised = extension
        .replaceFirst('.', '')
        .trim()
        .toLowerCase();
    if (normalised.isEmpty) return null;
    for (final TextSourceFormat format in TextSourceFormat.values) {
      if (format.extensions.contains(normalised)) return format;
    }
    return null;
  }
}

/// One of the four conversions that cannot run on this device.
///
/// Each names the format it produces and the reason it needs a server, because
/// "requires an internet connection" on its own reads as a business decision
/// rather than a technical one. It is not: rebuilding an editable Word document
/// from a page of glyph positions is a layout-reconstruction problem, and the
/// engines that do it well are large native ones that do not run on a phone.
enum OfficeConversion {
  pdfToWord(
    toolId: 'pdf-to-word',
    outputExtension: 'docx',
    endpoint: 'pdf-to-docx',
    label: 'Word document',
    detail:
        'Rebuilds paragraphs, headings and tables as editable text. Complex '
        'page furniture — multi-column spreads, floating text boxes — comes '
        'back approximately.',
  ),
  pdfToExcel(
    toolId: 'pdf-to-excel',
    outputExtension: 'xlsx',
    endpoint: 'pdf-to-xlsx',
    label: 'Excel workbook',
    detail:
        'Recovers ruled tables into rows and columns. A page with no table '
        'structure produces one column of text, which is the honest result '
        'rather than an invented grid.',
  ),
  pdfToPowerpoint(
    toolId: 'pdf-to-powerpoint',
    outputExtension: 'pptx',
    endpoint: 'pdf-to-pptx',
    label: 'PowerPoint deck',
    detail:
        'One slide per page, with text kept editable where the page was built '
        'from text rather than scanned.',
  ),
  officeToPdf(
    toolId: 'office-to-pdf',
    outputExtension: 'pdf',
    endpoint: 'office-to-pdf',
    label: 'PDF',
    detail:
        'Renders a Word, Excel or PowerPoint file the way its own application '
        'would print it, so fonts, tables and page breaks land where the '
        'document says.',
  );

  const OfficeConversion({
    required this.toolId,
    required this.outputExtension,
    required this.endpoint,
    required this.label,
    required this.detail,
  });

  /// The catalog id this conversion serves. One screen handles all four and
  /// resolves itself from the route's tool id through [forToolId].
  final String toolId;

  /// Without the dot.
  final String outputExtension;

  /// Path segment appended to [AppConfig.conversionApiBaseUrl].
  final String endpoint;

  final String label;
  final String detail;

  /// True when the input is a PDF rather than an Office document.
  bool get takesPdf => this != OfficeConversion.officeToPdf;

  static OfficeConversion? forToolId(String toolId) {
    for (final OfficeConversion conversion in OfficeConversion.values) {
      if (conversion.toolId == toolId) return conversion;
    }
    return null;
  }
}

/// Where a server-side conversion has got to.
///
/// The wire vocabulary of the conversion API, kept as an enum so an unknown
/// string from a future version of the service maps to [unknown] and is treated
/// as "still working" rather than crashing a poll loop.
enum ConversionStage {
  queued,
  running,
  succeeded,
  failed,
  unknown;

  bool get isTerminal =>
      this == ConversionStage.succeeded || this == ConversionStage.failed;

  /// Parses the `status` field of a job response.
  ///
  /// Generous on purpose: several plausible spellings map to the same stage
  /// because a client that rejects `"complete"` in favour of `"completed"` is a
  /// client that breaks on a server deploy it should have survived.
  static ConversionStage parse(String? raw) => switch ((raw ?? '')
      .trim()
      .toLowerCase()) {
    'queued' || 'pending' || 'accepted' || 'waiting' => ConversionStage.queued,
    'running' ||
    'processing' ||
    'in_progress' ||
    'started' => ConversionStage.running,
    'succeeded' ||
    'success' ||
    'completed' ||
    'complete' ||
    'done' => ConversionStage.succeeded,
    'failed' ||
    'failure' ||
    'error' ||
    'cancelled' ||
    'canceled' => ConversionStage.failed,
    _ => ConversionStage.unknown,
  };
}

/// A server-side conversion job as the client last saw it.
@immutable
class ConversionJob extends Equatable {
  const ConversionJob({
    required this.id,
    required this.stage,
    this.progress,
    this.downloadUrl,
    this.message,
  });

  final String id;
  final ConversionStage stage;

  /// 0.0–1.0 where the service reports one, null where it does not.
  final double? progress;

  /// Absolute or base-relative URL of the finished file. Present only once
  /// [stage] is [ConversionStage.succeeded].
  final String? downloadUrl;

  /// The service's own explanation of a failure. Shown to the user only after
  /// being checked for length — a stack trace is not a message.
  final String? message;

  bool get isTerminal => stage.isTerminal;

  bool get isDownloadable =>
      stage == ConversionStage.succeeded && (downloadUrl ?? '').isNotEmpty;

  @override
  List<Object?> get props => <Object?>[id, stage, progress, downloadUrl];
}
