import 'dart:io';

import '../../../core/error/result.dart';
import '../../pdf_operations/domain/page_selection.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import 'conversion.dart';

/// Conversions into and out of PDF.
///
/// A separate interface from [PdfOperationsRepository] rather than more methods
/// on it, because the two answer different questions. Everything there takes a
/// PDF and returns a PDF, on-device, with a page count that means something.
/// Half of what is here returns something that is *not* a PDF — a folder of
/// JPEGs, a text file, a Word document — and one of the four Office conversions
/// does not run on the device at all.
///
/// The shared contract still holds: every method returns a [Result] and never
/// throws, no method modifies its input, and output lands in the app's output
/// directory under a unique name.
///
/// **What is not here.** Assembling images into a PDF stays on
/// [PdfOperationsRepository.imagesToPdf], which the scanner has used since
/// Phase 4. The image-to-PDF tool is a second caller of that operation, not a
/// second implementation of it — one PDF-from-images writer means the scanner
/// and the tool cannot drift apart on how a page is sized.
abstract interface class ConversionRepository {
  /// Renders [selection] of [source] as one image file per page.
  ///
  /// An empty selection exports every page. Fails rather than producing partial
  /// output when any requested page cannot be rendered: an export of "all 40
  /// pages" that quietly produced 37 files is a result the user would not
  /// notice was wrong until they needed page 12.
  Future<Result<OperationOutput>> pdfToImages(
    SourceDocument source,
    ImageExportSettings settings, {
    PageSelection selection,
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes the text of [source] to a `.txt` file.
  ///
  /// Reads the text the document *contains*; it does not recognise text in a
  /// picture of a page. A scan therefore produces little or nothing, and
  /// [OperationOutput.note] says so and names OCR rather than leaving the user
  /// with an empty file and no explanation.
  Future<Result<OperationOutput>> pdfToText(
    SourceDocument source,
    TextExtractionSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Typesets a TXT, HTML or RTF file as a paginated PDF.
  ///
  /// [format] is resolved from the file's extension by the caller so that an
  /// unsupported type is refused on the screen, with the extension named, rather
  /// than arriving here to be guessed at.
  ///
  /// Markup is stripped, not rendered. A heading becomes a line of text at the
  /// body size. That is a real limitation and the screen states it before the
  /// button is pressed — see `text_to_pdf_engine.dart` for why rendering HTML
  /// properly is a browser's job rather than a PDF library's.
  Future<Result<OperationOutput>> textToPdf(
    File source,
    TextSourceFormat format,
    TextToPdfSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes out the images embedded in [source] as separate files.
  ///
  /// This is not "render each page" — that is [pdfToImages]. It recovers the
  /// original embedded bitmaps at their own resolution, which is the reason
  /// anyone asks for it: the photograph inside the report, not a picture of the
  /// page the photograph is on.
  ///
  /// Streams in an encoding this cannot decode are skipped and counted, and
  /// [OperationOutput.note] reports how many. See `embedded_image_engine.dart`
  /// for which encodings those are and why.
  Future<Result<OperationOutput>> extractEmbeddedImages(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Runs one of the four conversions that need the conversion service.
  ///
  /// [source] is a PDF for three of them and an Office document for
  /// [OfficeConversion.officeToPdf]; [OfficeConversion.takesPdf] says which.
  ///
  /// Uploads, polls until the job is terminal, then downloads. Every stage
  /// reports progress, because a conversion that sits at zero for forty seconds
  /// while a server works is indistinguishable from one that has hung.
  Future<Result<OperationOutput>> convertViaService(
    File source,
    OfficeConversion conversion, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Whether the conversion service has somewhere to be reached at.
  ///
  /// False when [AppConfig.conversionApiBaseUrl] has been built out to nothing,
  /// which is how a build declares that it ships without the service. The four
  /// Office screens read this to say "not part of this build" instead of
  /// offering a button that will spend ten seconds failing to resolve a host.
  bool get isServiceConfigured;
}
