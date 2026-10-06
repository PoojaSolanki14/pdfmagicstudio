import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/data/pdf_engine.dart';
import '../../pdf_operations/domain/page_selection.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../domain/conversion.dart';
import '../domain/conversion_repository.dart';
import 'conversion_api_client.dart';
import 'embedded_image_engine.dart';
import 'page_image_exporter.dart';
import 'text_extraction_engine.dart';
import 'text_to_pdf_engine.dart';

/// Conversions backed by Syncfusion, the platform rasterisers, and — for the
/// four Office formats — the conversion service.
///
/// Owns the same three things [SyncfusionPdfOperationsRepository] owns and the
/// engines deliberately do not: where output goes, what it is called, and how an
/// engine's typed outcome becomes a user-facing [Failure]. It also owns one thing
/// that repository does not have to think about, because everything it produces
/// is a single PDF: **moving a directory of results out of scratch and into the
/// output folder, atomically enough that a failure leaves nothing behind.**
///
/// A 40-page export is 40 files. Writing them straight into the user's output
/// directory and failing on page 39 would leave 38 orphans with no sheet to
/// explain them, so every multi-file job renders into a temporary directory first
/// and is only published once it is known to be complete.
class SyncfusionConversionRepository implements ConversionRepository {
  SyncfusionConversionRepository(
    FileSystemService fileSystem, {
    PageImageExporter? exporter,
    ConversionApiClient? apiClient,
  }) : _fileSystem = fileSystem,
       _exporter = exporter ?? PageImageExporter(fileSystem),
       _api = apiClient ?? ConversionApiClient();

  final FileSystemService _fileSystem;

  /// Renders pages to image files. Injectable because it is the collaborator here
  /// that talks to a platform channel, and a test has no rasteriser.
  final PageImageExporter _exporter;

  /// Injectable for the same reason, and more urgently: this is the only part of
  /// the app that needs a server, and a test must be able to supply a fake one.
  final ConversionApiClient _api;

  @override
  bool get isServiceConfigured => _api.isConfigured;

  // -------------------------------------------------------------------------
  // Out of PDF
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> pdfToImages(
    SourceDocument source,
    ImageExportSettings settings, {
    PageSelection selection = PageSelection.empty,
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    // The rasterisers take bytes and no password, so an encrypted document cannot
    // be rendered even by someone who has already unlocked it here. Said before
    // any work starts, and naming the tool that fixes it — the same answer
    // compression gives, because it is the same limitation.
    if ((source.password ?? '').isNotEmpty) {
      return _validation(
        'A password-protected document cannot be rendered. Remove the password '
        'with Unlock first, then export.',
      );
    }

    final PageSelection wanted = selection.isEmpty
        ? PageSelection.everyPageOf(source.pageCount)
        : selection.clampTo(source.pageCount);

    if (wanted.isEmpty) {
      return _validation('Choose at least one page to export.');
    }

    return guardAsync<OperationOutput>(() async {
      final PageImageExport rendered = await _exporter.export(
        source.file,
        pageIndices: wanted.toIndices(),
        settings: settings,
        stem: source.displayName,
        onProgress: onProgress,
      );

      try {
        if (!rendered.isComplete) {
          AppLogger.warn(
            'Image export rendered ${rendered.pages.length} of '
            '${rendered.requested} pages',
          );
          throw PdfFailure(
            message: rendered.pages.isEmpty
                ? 'None of those pages could be rendered. The document may be '
                      'damaged.'
                : '${rendered.missingCount} of ${rendered.requested} pages '
                      'could not be rendered, so nothing was saved rather than '
                      'leaving a gap in the middle of the export.',
          );
        }

        onProgress?.call(
          const JobProgress(fraction: 0.95, label: 'Saving the images'),
        );

        final List<File> published = _publish(
          rendered.pages.map((ExportedPage page) => page.file).toList(),
          nameFor: (int index) =>
              '${source.displayName} — page '
              '${rendered.pages[index].pageIndex + 1}',
          extension: settings.format.extension,
        );

        return OperationOutput(
          files: published,
          toolId: 'pdf-to-image',
          sourceBytes: source.sizeBytes,
          note: _exportNote(rendered, settings),
        );
      } finally {
        await _fileSystem.deleteQuietly(rendered.scratch);
      }
    });
  }

  /// What an export has to admit to. Null when there is nothing to say — a note
  /// that appears every time stops being read by the time it matters.
  static String? _exportNote(
    PageImageExport rendered,
    ImageExportSettings settings,
  ) {
    if (rendered.pages.length < 2) return null;
    // Worth saying once: people export at Print resolution without realising 40
    // pages of it is most of a gigabyte, and discover it when the share fails.
    if (settings.resolution == ImageResolution.print &&
        rendered.pages.length >= 20) {
      return 'These are full print-resolution images, which is why there are so '
          'many megabytes of them. A lower resolution is a fraction of the size '
          'if you only need to look at or send them.';
    }
    return null;
  }

  @override
  Future<Result<OperationOutput>> pdfToText(
    SourceDocument source,
    TextExtractionSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    final File target = _fileSystem.outputFile(
      outputName ?? source.displayName,
      extension: '.txt',
    );

    final Result<TextExtractionOutcome> result =
        await IsolateRunner.runWithProgress<
          ExtractTextRequest,
          TextExtractionOutcome
        >(
          runExtractTextJob,
          ExtractTextRequest(
            sourcePath: source.path,
            outputPath: target.path,
            preserveLayout: settings.mode.isLayoutPreserved,
            markPageBreaks: settings.markPageBreaks,
            password: source.password,
          ),
          onProgress: onProgress,
          debugLabel: 'pdf-to-text',
        );

    return result.fold(
      onSuccess: (TextExtractionOutcome outcome) => _outputFrom(
        outcome.engine,
        toolId: 'pdf-to-text',
        sourceBytes: source.sizeBytes,
        debugLabel: 'pdf-to-text',
        note: _extractionNote(outcome),
      ),
      onFailure: Result<OperationOutput>.failure,
    );
  }

  /// The one thing a user must be told about an extraction that "worked".
  ///
  /// A scan produces an almost-empty file, and without this the tool looks
  /// broken. Naming OCR turns a dead end into the next step.
  static String? _extractionNote(TextExtractionOutcome outcome) {
    if (outcome.isProbablyScanned) {
      return 'This document has no text in it — its pages are images of text, '
          'which is what a scan or a photographed page is. Run OCR on it first '
          'and the words become real text that this tool can pull out.';
    }
    if (outcome.isPartiallyScanned) {
      final int without = outcome.pageCount - outcome.pagesWithText;
      return '$without of ${outcome.pageCount} pages had no readable text and '
          'are blank in this file — they are almost certainly scanned. OCR '
          'would recover them.';
    }
    return null;
  }

  @override
  Future<Result<OperationOutput>> extractEmbeddedImages(
    SourceDocument source, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    if ((source.password ?? '').isNotEmpty) {
      return _validation(
        'The images inside an encrypted document are encrypted with it. Remove '
        'the password with Unlock first, then extract.',
      );
    }

    return guardAsync<OperationOutput>(() async {
      final Directory scratch = await _fileSystem.tempSubdirectory(
        prefix: 'images',
      );

      try {
        final Result<EmbeddedImageOutcome> result =
            await IsolateRunner.runWithProgress<
              ExtractImagesRequest,
              EmbeddedImageOutcome
            >(
              runExtractImagesJob,
              ExtractImagesRequest(
                sourcePath: source.path,
                outputDirectoryPath: scratch.path,
                stem: source.displayName,
              ),
              onProgress: onProgress,
              debugLabel: 'extract-images',
            );

        final Failure? failure = result.failureOrNull;
        if (failure != null) throw failure;

        final EmbeddedImageOutcome outcome = result.valueOrNull!;
        if (outcome.engine.isFailure) {
          throw _imageExtractionFailure(outcome);
        }

        final List<File> written = outcome.engine.outputPaths
            .map(File.new)
            .where((File f) => f.existsSync())
            .toList(growable: false);

        if (written.isEmpty) {
          throw const PdfFailure(
            message: 'The images could not be written. Check your free space.',
          );
        }

        final List<File> published = _publish(
          written,
          nameFor: (int index) => '${source.displayName} — image ${index + 1}',
          // Kept per file: a document mixes JPEG photographs with PNG diagrams,
          // and renaming a PNG to `.jpg` would produce a file nothing opens.
          extensionFor: (int index) =>
              p.extension(written[index].path).replaceFirst('.', ''),
        );

        return OperationOutput(
          files: published,
          toolId: 'extract-images',
          sourceBytes: source.sizeBytes,
          note: _imageExtractionNote(outcome),
        );
      } finally {
        await _fileSystem.deleteQuietly(scratch);
      }
    });
  }

  /// Distinguishes "no images in it" from "images we cannot read".
  ///
  /// Both come back as [EngineError.emptyResult], and they are entirely different
  /// answers: the first means the user was wrong about the document, the second
  /// means the tool was not able to do its job and should say so.
  static Failure _imageExtractionFailure(EmbeddedImageOutcome outcome) {
    if (outcome.engine.error == EngineError.passwordRequired) {
      return const PdfPasswordFailure(
        message:
            'This document is encrypted, and the images inside it are encrypted '
            'with it. Unlock it first.',
      );
    }

    if (outcome.unsupported > 0) {
      return ValidationFailure(
        message:
            'This document has ${outcome.unsupported} '
            '${outcome.unsupported == 1 ? 'image' : 'images'} in it, but '
            '${outcome.unsupported == 1 ? 'it is' : 'they are'} stored in an '
            'encoding this app cannot read — JPEG 2000, fax or JBIG2, most '
            'likely. Exporting the pages as images will capture '
            '${outcome.unsupported == 1 ? 'it' : 'them'} instead.',
        code: 'images_unsupported',
      );
    }

    if (outcome.trivial > 0) {
      return const ValidationFailure(
        message:
            'The only images in this document are rules and spacers a few '
            'pixels across, so there is nothing worth saving. If you wanted '
            'pictures of the pages themselves, use PDF to Image.',
        code: 'images_trivial',
      );
    }

    return const ValidationFailure(
      message:
          'There are no embedded images in this document. If you wanted '
          'pictures of the pages, use PDF to Image instead.',
      code: 'images_none',
    );
  }

  static String? _imageExtractionNote(EmbeddedImageOutcome outcome) {
    final List<String> parts = <String>[];
    if (outcome.unsupported > 0) {
      parts.add(
        '${outcome.unsupported} '
        '${outcome.unsupported == 1 ? 'image was' : 'images were'} in an '
        'encoding this app cannot read and '
        '${outcome.unsupported == 1 ? 'is' : 'are'} not here',
      );
    }
    if (outcome.trivial > 0) {
      parts.add(
        '${outcome.trivial} '
        '${outcome.trivial == 1 ? 'was' : 'were'} too small to be a picture '
        '(rules and spacers) and '
        '${outcome.trivial == 1 ? 'was' : 'were'} skipped',
      );
    }
    if (parts.isEmpty) return null;
    return '${parts.join('; ')}.';
  }

  // -------------------------------------------------------------------------
  // Into PDF
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> textToPdf(
    File source,
    TextSourceFormat format,
    TextToPdfSettings settings, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    if (!source.existsSync()) {
      return _validation('That file is no longer where the app expected it.');
    }

    final int sourceBytes = source.lengthSync();
    if (sourceBytes == 0) {
      return _validation('That file is empty, so there is nothing to typeset.');
    }

    final File target = _fileSystem.outputFile(
      outputName ?? p.basenameWithoutExtension(source.path),
    );

    final Result<EngineOutcome> result =
        await IsolateRunner.runWithProgress<TextToPdfRequest, EngineOutcome>(
          runTextToPdfJob,
          TextToPdfRequest(
            sourcePath: source.path,
            outputPath: target.path,
            formatIndex: format.index,
            fontSize: settings.effectiveFontSize,
            marginPoints: settings.effectiveMargin,
            isMonospaced: settings.isMonospaced,
          ),
          onProgress: onProgress,
          debugLabel: 'text-to-pdf',
        );

    return result.fold(
      onSuccess: (EngineOutcome outcome) => _outputFrom(
        outcome,
        toolId: 'text-to-pdf',
        sourceBytes: sourceBytes,
        debugLabel: 'text-to-pdf',
        // Said on success rather than only on the screen beforehand, because the
        // person who reads the result sheet is not always the person who read the
        // notice — a document handed over to be converted, then opened later.
        note: format.losesFormatting
            ? 'The ${format.label} formatting is not in this PDF — headings, '
                  'bold, colour and tables become plain text. The words, their '
                  'order and their paragraphs are all there.'
            : null,
      ),
      onFailure: Result<OperationOutput>.failure,
    );
  }

  // -------------------------------------------------------------------------
  // Off the device
  // -------------------------------------------------------------------------

  @override
  Future<Result<OperationOutput>> convertViaService(
    File source,
    OfficeConversion conversion, {
    String? outputName,
    JobProgressCallback? onProgress,
  }) async {
    if (!source.existsSync()) {
      return _validation('That file is no longer where the app expected it.');
    }

    final int sourceBytes = source.lengthSync();
    final File target = _fileSystem.outputFile(
      outputName ?? p.basenameWithoutExtension(source.path),
      extension: '.${conversion.outputExtension}',
    );

    return guardAsync<OperationOutput>(() async {
      await _api.convert(
        source: source,
        conversion: conversion,
        target: target,
        onProgress: onProgress,
      );

      return OperationOutput(
        files: <File>[target],
        toolId: conversion.toolId,
        sourceBytes: sourceBytes,
      );
    });
  }

  // -------------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------------

  /// Moves finished files out of scratch and into the output directory.
  ///
  /// Rename first, copy second. A rename is atomic and instant, but it fails
  /// across filesystems — and on Android the cache directory and the documents
  /// directory can genuinely be different mounts, so the copy is not a
  /// belt-and-braces fallback but the path that runs on real devices.
  ///
  /// [nameFor] receives the index in [files] so a caller can name by source page
  /// rather than by position. [extensionFor] overrides [extension] per file, for
  /// a job whose outputs are not all the same format.
  List<File> _publish(
    List<File> files, {
    required String Function(int index) nameFor,
    String? extension,
    String Function(int index)? extensionFor,
  }) {
    final List<File> published = <File>[];

    for (int i = 0; i < files.length; i++) {
      final String ext = extensionFor?.call(i) ?? extension ?? 'dat';
      final File target = _fileSystem.outputFile(
        nameFor(i),
        extension: '.$ext',
      );

      try {
        published.add(files[i].renameSync(target.path));
      } on FileSystemException {
        published.add(files[i].copySync(target.path));
      }
    }

    return published;
  }

  /// Turns an engine outcome into a [Result], the way
  /// `SyncfusionPdfOperationsRepository._run` does for the operations that
  /// produce a PDF.
  ///
  /// Not shared with that one because the shapes differ: several jobs here return
  /// their own outcome type wrapping an [EngineOutcome], and the note is composed
  /// from those extra counts rather than from the engine alone.
  Result<OperationOutput> _outputFrom(
    EngineOutcome outcome, {
    required String toolId,
    required int sourceBytes,
    required String debugLabel,
    String? note,
  }) {
    if (outcome.isFailure) {
      AppLogger.warn(
        '$debugLabel failed: ${outcome.error} (${outcome.detail ?? '—'})',
      );
      return Result<OperationOutput>.failure(
        _failureFor(outcome.error!, toolId),
      );
    }

    final List<File> files = outcome.outputPaths
        .map(File.new)
        .where((File f) => f.existsSync())
        .toList(growable: false);

    if (files.isEmpty) {
      return const FailureResult<OperationOutput>(
        PdfFailure(message: 'The operation produced no output.'),
      );
    }

    return Result<OperationOutput>.success(
      OperationOutput(
        files: files,
        toolId: toolId,
        pageCount: outcome.pageCount == 0 ? null : outcome.pageCount,
        sourceBytes: sourceBytes,
        note: note,
      ),
    );
  }

  Future<Result<OperationOutput>> _validation(String message) async =>
      FailureResult<OperationOutput>(ValidationFailure(message: message));

  /// The same mapping the operations repository does, with the two messages that
  /// need to be different here.
  ///
  /// `emptyResult` means "no pages" for a page operation and something specific
  /// per tool here — an empty text file, a file with nothing to typeset — and a
  /// message saying "that would leave nothing to save" would be baffling on
  /// either screen.
  static Failure _failureFor(
    EngineError error,
    String toolId,
  ) => switch (error) {
    EngineError.emptyResult => switch (toolId) {
      'pdf-to-text' => const ValidationFailure(
        message:
            'There is no text in this document to extract. If its pages are '
            'scans, run OCR on it first.',
      ),
      'text-to-pdf' => const ValidationFailure(
        message:
            'There is nothing in that file to typeset — it is empty, or '
            'everything in it was markup rather than text.',
      ),
      _ => const ValidationFailure(
        message: 'That produced nothing worth saving.',
      ),
    },
    EngineError.passwordRequired => const PdfPasswordFailure(
      message: 'That document is password protected. Unlock it first.',
    ),
    EngineError.corruptDocument => const PdfFailure(
      message: 'That document could not be read. It may be damaged.',
    ),
    EngineError.sourceMissing => const StorageFailure(
      message: 'That file is no longer where the app expected it.',
    ),
    EngineError.writeFailed => const StorageFailure(
      message: 'The result could not be saved. Check your free space.',
    ),
    EngineError.nothingGained => const ValidationFailure(
      message: 'There was nothing to gain here, so nothing was saved.',
    ),
    EngineError.unknown => const PdfFailure(),
  };
}
