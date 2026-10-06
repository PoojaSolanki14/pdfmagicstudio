import 'dart:async';
import 'dart:io';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/file_system_service.dart';
import '../../../core/services/isolate_runner.dart';
import '../../convert/data/text_extraction_engine.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_document.dart';
import '../domain/ai_repository.dart';
import '../domain/ai_task.dart';
import 'ai_api_client.dart';

/// [AiRepository] over the AI gateway.
///
/// Three responsibilities, and the split is the point: text extraction happens
/// **on this device** with the Phase 8 engine, [AiApiClient] speaks HTTP and
/// knows nothing about PDFs, and this class joins them.
///
/// That ordering is what keeps the file on the phone. The gateway is sent the
/// words the document contains and nothing else — not the PDF, not its embedded
/// photographs, not its fonts. A user who asks a question about a report with a
/// scanned signature on page one has not uploaded that signature.
class GatewayAiRepository implements AiRepository {
  // Named parameters cannot begin with an underscore, so the initializing
  // formal this lint asks for is not expressible here.
  // ignore_for_file: prefer_initializing_formals
  GatewayAiRepository(
    FileSystemService fileSystem, {
    required AiApiClient apiClient,
  }) : _fileSystem = fileSystem,
       _client = apiClient;

  final FileSystemService _fileSystem;
  final AiApiClient _client;

  @override
  bool get isConfigured => _client.isConfigured;

  // ---------------------------------------------------------------------------
  // Preparation
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AiDocument>> prepare(
    SourceDocument source, {
    JobProgressCallback? onProgress,
  }) async {
    // Written to scratch rather than to the output folder: this is an
    // intermediate nobody asked for, and the Files tab is a PDF library.
    final File scratch = _fileSystem.tempFile(extension: '.txt', prefix: 'ai');

    try {
      onProgress?.call(
        const JobProgress(fraction: 0.05, label: 'Reading the document'),
      );

      final Result<TextExtractionOutcome> extracted =
          await IsolateRunner.runWithProgress<
            ExtractTextRequest,
            TextExtractionOutcome
          >(
            runExtractTextJob,
            ExtractTextRequest(
              sourcePath: source.path,
              outputPath: scratch.path,
              // Reading order, not visual layout. Column alignment padded with
              // spaces helps a human reading a log and costs a model context for
              // whitespace that carries no meaning.
              preserveLayout: false,
              // Page markers are what make a citation possible at all — without
              // them the gateway has one undifferentiated wall of text and no
              // way to say which page an answer came from.
              markPageBreaks: true,
              password: source.password,
            ),
            onProgress: (JobProgress progress) => onProgress?.call(
              JobProgress(
                fraction: progress.isIndeterminate
                    ? -1
                    : 0.05 + progress.fraction.clamp(0.0, 1.0) * 0.35,
                label: 'Reading the document',
              ),
            ),
            debugLabel: 'ai-extract',
          );

      final Failure? extractionFailure = extracted.failureOrNull;
      if (extractionFailure != null) {
        return Result<AiDocument>.failure(extractionFailure);
      }

      final TextExtractionOutcome outcome = extracted.valueOrNull!;
      final String text = scratch.existsSync()
          ? await scratch.readAsString()
          : '';

      // A scan yields nothing to ask about. Returned as a document reporting
      // zero usable text rather than as a failure: "this is a scan, run OCR
      // first" is a useful answer and an error is not. The screen checks
      // `isEffectivelyEmpty` before offering to send anything.
      if (text.trim().length < AiDocument.minimumUsefulCharacters) {
        return Result<AiDocument>.success(
          AiDocument(
            handle: '',
            contentHash: await _hashOf(source),
            fileName: source.displayName,
            pageCount: outcome.pageCount,
            characterCount: text.trim().length,
          ),
        );
      }

      if (text.length > AiDocument.maximumCharacters) {
        return const Result<AiDocument>.failure(
          ValidationFailure(
            message:
                'That document holds more text than these tools can work with. '
                'Splitting it into parts first will get it through.',
            code: 'ai_document_too_large',
          ),
        );
      }

      onProgress?.call(
        const JobProgress(fraction: 0.45, label: 'Sending the text'),
      );

      final AiDocument prepared = await _client.prepare(
        text: text,
        fileName: source.displayName,
        contentHash: await _hashOf(source),
        pageCount: outcome.pageCount,
      );

      onProgress?.call(const JobProgress(fraction: 1, label: 'Ready'));
      return Result<AiDocument>.success(prepared);
    } catch (error, stackTrace) {
      return Result<AiDocument>.failure(ErrorMapper.map(error, stackTrace));
    } finally {
      // The extracted text is the user's document in plain form. It is deleted
      // as soon as it has been sent rather than left in the cache for the
      // temp sweep to find later.
      await _fileSystem.deleteQuietly(scratch);
    }
  }

  Future<String> _hashOf(SourceDocument source) async {
    try {
      return await _fileSystem.quickHash(source.file);
    } catch (error) {
      // Only used for de-duplication on the gateway; a document that cannot be
      // fingerprinted still works, it just does not benefit from a warm cache.
      AppLogger.debug(
        'Could not fingerprint ${source.displayName}',
        data: error,
      );
      return '';
    }
  }

  // ---------------------------------------------------------------------------
  // Chat
  // ---------------------------------------------------------------------------

  @override
  Stream<AiChunk> ask(
    AiDocument document,
    String question, {
    List<AiMessage> history = const <AiMessage>[],
  }) => _client.streamChat(
    handle: document.handle,
    question: question,
    history: history,
  );

  // ---------------------------------------------------------------------------
  // Tasks
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AiTaskOutput>> run(
    AiDocument document,
    AiTaskRequest request, {
    JobProgressCallback? onProgress,
  }) async {
    try {
      onProgress?.call(
        JobProgress(fraction: -1, label: 'Running ${request.task.label}'),
      );

      final AiTaskResponse response = await _client.runTask(
        handle: document.handle,
        request: request,
      );

      if (response.wasRefused) {
        // A refusal is the model's decision, not a malfunction. Surfaced as a
        // validation failure rather than a network one so the retry affordance
        // that `Failure.isRetryable` drives stays off — pressing "try again" on
        // a refusal just spends the user's allowance to be told no twice.
        return Result<AiTaskOutput>.failure(
          ValidationFailure(
            message: response.refusalReason!,
            code: 'ai_refused',
          ),
        );
      }

      final List<File> files = await _writeArtefacts(
        response.artefacts,
        document: document,
      );

      if (!response.hasAnything(files)) {
        return const Result<AiTaskOutput>.failure(
          PdfFailure(
            message:
                'The service answered but produced nothing. That usually means '
                'the document had nothing of this kind in it.',
            code: 'ai_empty_result',
          ),
        );
      }

      return Result<AiTaskOutput>.success(
        AiTaskOutput(
          task: request.task,
          text: response.text,
          citations: response.citations,
          files: files,
          note: response.note,
        ),
      );
    } catch (error, stackTrace) {
      return Result<AiTaskOutput>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  /// Writes the gateway's inline files into the output folder.
  ///
  /// Named after the source document rather than after whatever the gateway
  /// called them, so a folder holding three extractions is readable. A
  /// collision gets a ` (2)` suffix rather than overwriting, like every other
  /// output in the app.
  Future<List<File>> _writeArtefacts(
    List<AiArtefact> artefacts, {
    required AiDocument document,
  }) async {
    final List<File> written = <File>[];

    for (int index = 0; index < artefacts.length; index++) {
      final AiArtefact artefact = artefacts[index];
      final String stem = artefacts.length == 1
          ? '${document.displayStem} tables'
          : '${document.displayStem} table ${index + 1}';

      final File target = _fileSystem.outputFile(stem, extension: '.csv');
      await target.writeAsString(artefact.content);
      written.add(target);
    }

    return written;
  }
}

extension on AiTaskResponse {
  /// Whether this response amounts to anything the user can be shown.
  bool hasAnything(List<File> files) =>
      text.trim().isNotEmpty || files.isNotEmpty;
}

extension on AiDocument {
  /// The file name without its extension, for naming outputs.
  String get displayStem =>
      fileName.endsWith('.pdf') || fileName.endsWith('.PDF')
      ? fileName.substring(0, fileName.length - 4)
      : fileName;
}
