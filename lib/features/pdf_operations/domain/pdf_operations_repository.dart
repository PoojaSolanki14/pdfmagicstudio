import '../../../core/error/result.dart';
import '../../../core/services/isolate_runner.dart';
import 'compression.dart';
import 'document_settings.dart';
import 'page_layout.dart';
import 'page_overlay.dart';
import 'page_plan.dart';
import 'page_selection.dart';
import 'pdf_operation.dart';
import 'redaction.dart';

/// Progress callback shared by every operation.
typedef JobProgressCallback = void Function(JobProgress progress);

/// Page-level PDF operations.
///
/// Every method returns a [Result] and never throws, and every one of them does
/// its work on a background isolate — a 300-page document takes seconds to
/// re-serialise, which is well past the point where the platform thread would
/// drop frames and Android would start counting towards an ANR.
///
/// Outputs are written into the app's output directory with a unique name; no
/// method ever modifies its input. That is not defensiveness for its own sake:
/// these tools are destructive by nature, and a user who splits a document and
/// dislikes the result must still have the original.
abstract interface class PdfOperationsRepository {
  /// Concatenates [sources] in the order given.
  ///
  /// [outputName] is the stem of the file to write; a collision gets a ` (2)`
  /// suffix rather than overwriting.
  Future<Result<OperationOutput>> merge(
    List<SourceDocument> sources, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Divides [source] according to [mode], producing one file per resulting
  /// range.
  Future<Result<OperationOutput>> split(
    SourceDocument source,
    SplitMode mode, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes a copy of [source] containing only [selection].
  Future<Result<OperationOutput>> extractPages(
    SourceDocument source,
    PageSelection selection, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes a copy of [source] with [selection] removed.
  Future<Result<OperationOutput>> deletePages(
    SourceDocument source,
    PageSelection selection, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Turns [selection] by [turn]. An empty selection rotates every page.
  Future<Result<OperationOutput>> rotatePages(
    SourceDocument source,
    PageSelection selection,
    PageTurn turn, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Applies an arbitrary reorder / rotate / delete / duplicate plan.
  ///
  /// The general case behind organise-pages, and the shared implementation of
  /// extract, delete and rotate — each of those is a plan with a particular
  /// shape. [toolId] is what the produced file is attributed to in the library,
  /// so it names the tool the *user* invoked rather than this method.
  ///
  /// Where the plan happens to be a simple subsequence the implementation takes
  /// the lossless path; see [PagePlan.isLossless].
  Future<Result<OperationOutput>> applyPlan(
    SourceDocument source,
    PagePlan plan, {
    String? outputName,
    JobProgressCallback? onProgress,
    String toolId,
  });

  /// Trims [insets] off every page in [selection]; an empty selection crops the
  /// whole document.
  Future<Result<OperationOutput>> cropPages(
    SourceDocument source,
    PageSelection selection,
    CropInsets insets, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Assembles [imagePaths] into a paged PDF, in the order given.
  ///
  /// Used by the scanner to save a finished capture, and by the Phase 8
  /// image-to-PDF tool. Images that cannot be decoded are skipped rather than
  /// failing the batch — nineteen good scans beat none.
  Future<Result<OperationOutput>> imagesToPdf(
    List<String> imagePaths, {
    required String outputName,
    PageLayout layout,
    String toolId,
    JobProgressCallback? onProgress,
  });

  /// Writes [lines] over [source] as an invisible, selectable text layer.
  ///
  /// Turns a scan into a document that other readers can search. Each line's
  /// rectangle is normalised 0–1 against the page as displayed, which is the
  /// space OCR works in.
  Future<Result<OperationOutput>> addTextLayer(
    SourceDocument source,
    List<TextLayerLine> lines, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Paints [marks] permanently onto the pages of [source].
  ///
  /// Behind draw, add-text and sign. The marks become page content rather than
  /// PDF annotation objects, so they render identically in every reader and
  /// cannot be selected away — which is what someone signing a form wants, and
  /// the opposite of what the annotate tool provides.
  Future<Result<OperationOutput>> stamp(
    SourceDocument source,
    List<StampMark> marks, {
    String? outputName,
    String toolId,
    JobProgressCallback? onProgress,
  });

  /// Encrypts [source], or changes what an encrypted copy of it permits.
  ///
  /// Behind both protect and set-permissions: an open password and a permission
  /// set are two parts of one `/Encrypt` dictionary, so they are one operation
  /// with two screens rather than two operations that could disagree.
  ///
  /// The output is always a full rewrite, never an incremental update — see
  /// `document_engine.dart` for why that distinction has a security label on it.
  Future<Result<OperationOutput>> protect(
    SourceDocument source,
    DocumentProtection protection, {
    String? outputName,
    String toolId,
    JobProgressCallback? onProgress,
  });

  /// Writes an unencrypted copy of [source].
  ///
  /// [SourceDocument.password] must already be the working one: this removes a
  /// password the user knows, it does not recover one they do not.
  Future<Result<OperationOutput>> removeProtection(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Replaces the document's own title, author, subject and keywords.
  ///
  /// Every field is written, empty ones included, so this can strip properties
  /// as well as set them.
  Future<Result<OperationOutput>> updateProperties(
    SourceDocument source,
    DocumentProperties properties, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Stamps [watermark] across [selection], or the whole document when it is
  /// empty.
  Future<Result<OperationOutput>> addWatermark(
    SourceDocument source,
    Watermark watermark, {
    PageSelection selection,
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes running text into the top and bottom margins.
  ///
  /// Behind both page numbers and headers/footers. `{date}`, `{title}` and
  /// `{name}` are resolved here — the isolate has neither a clock nor the
  /// document's name — and `{n}` and `{total}` are resolved per page by the
  /// engine.
  Future<Result<OperationOutput>> addRunningText(
    SourceDocument source,
    RunningTextSpec spec, {
    PageSelection selection,
    String? outputName,
    String toolId,
    JobProgressCallback? onProgress,
  });

  /// Permanently removes the marked areas of [plan] from [source].
  ///
  /// The marked pages are re-rendered and rebuilt from pixels, so what was
  /// under a box is gone rather than covered — and so those pages lose their
  /// selectable text. Fails rather than producing partial output if any marked
  /// page cannot be rendered, because a document that looks redacted and is not
  /// is the worst possible result.
  Future<Result<OperationOutput>> redact(
    SourceDocument source,
    RedactionPlan plan, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Writes a smaller copy of [source], or reports that there is none to write.
  ///
  /// Two mechanisms behind one method, chosen by [CompressionSettings.level]:
  /// a structural rewrite that changes no page, or a rebuild in which every
  /// page becomes an image. They are one operation because the user is asking
  /// one question — make this smaller — and splitting them into two tools would
  /// force them to understand PDF internals to pick one.
  ///
  /// Fails rather than succeeding when the result is no smaller than the
  /// source; see `compression_engine.dart` for why writing that file would be
  /// the wrong answer.
  Future<Result<OperationOutput>> compress(
    SourceDocument source,
    CompressionSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Rebuilds a document that will not open, as far as it can be rebuilt.
  ///
  /// Recovers from a broken index, from rubbish wrapped around an intact file,
  /// and from a handful of unreadable pages in an otherwise sound document.
  /// Where pages had to be left out, [OperationOutput.note] says how many.
  Future<Result<OperationOutput>> repair(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  });

  /// Reads the page count of a file that is not in the library yet, so a picked
  /// document can be turned into a [SourceDocument].
  Future<Result<int>> pageCountOf(String path, {String? password});
}
