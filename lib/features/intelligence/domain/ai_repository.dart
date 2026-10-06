import 'dart:io';

import '../../../core/error/result.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import 'ai_conversation.dart';
import 'ai_document.dart';
import 'ai_task.dart';

/// What a finished non-conversational task produced.
///
/// Two shapes rather than one, because the tools genuinely produce two things:
/// a summary is text the user reads in the app, and a table extraction is a
/// `.csv` that belongs in the output folder and the share sheet. Phase 8
/// established that rule — the Files tab is a PDF library — and this keeps to it.
class AiTaskOutput {
  const AiTaskOutput({
    required this.task,
    this.text = '',
    this.citations = const <AiCitation>[],
    this.files = const <File>[],
    this.note,
  });

  final AiTask task;

  /// The answer, for the tasks that produce prose.
  final String text;

  final List<AiCitation> citations;

  /// Files written to the output directory, for the tasks that produce them.
  final List<File> files;

  /// A qualifier worth showing beside the result — how many tables were found,
  /// how many pages held no text. Distinct from the answer itself.
  final String? note;

  bool get hasText => text.trim().isNotEmpty;

  bool get hasFiles => files.isNotEmpty;
}

/// The AI gateway, as the rest of the app sees it.
///
/// **Every method here leaves the device.** That is the second time this app
/// makes that trade — Phase 8 was the first — and the screens say so before
/// anything is sent, not after. Unlike the conversion service, this one is sent
/// the document's *text* rather than the file: the model needs words, and
/// shipping the whole PDF would upload embedded images and fonts nobody is going
/// to read.
///
/// **Preparation is separate from asking, deliberately.** A caller could pass a
/// document to every question and the interface would be shorter. It would also
/// re-upload a hundred pages per follow-up. [prepare] does that work once and
/// returns a handle; everything after refers to the handle. See [AiDocument].
abstract interface class AiRepository {
  /// False when this build has no gateway configured. Checked before anything
  /// is offered, so the screen can say the capability is not part of this copy
  /// of the app rather than failing at the first request.
  bool get isConfigured;

  /// Extracts [source]'s text, sends it up, and returns the handle to ask
  /// against.
  ///
  /// Extraction runs on this device using the Phase 8 engine, which means the
  /// gateway never receives the PDF itself — only the words in it. A document
  /// that yields no text comes back as an [AiDocument] reporting that, rather
  /// than as a failure: "this is a scan, run OCR first" is a useful answer and
  /// an error is not.
  Future<Result<AiDocument>> prepare(
    SourceDocument source, {
    JobProgressCallback? onProgress,
  });

  /// Asks a question and streams the answer.
  ///
  /// Streamed rather than awaited because the first token arrives in about a
  /// second and the last one can be a minute later; a spinner for that whole
  /// window is indistinguishable from a hang. The stream emits [AiChunk]s and
  /// closes; it does not throw — a failure arrives as an error on the stream so
  /// the partial answer already on screen survives it.
  ///
  /// [history] is the conversation so far. The gateway is stateless about
  /// conversations even though it holds the document: the app owns the thread,
  /// which is what lets a user clear it without a round trip.
  Stream<AiChunk> ask(
    AiDocument document,
    String question, {
    List<AiMessage> history = const <AiMessage>[],
  });

  /// Runs one of the four non-conversational tasks to completion.
  ///
  /// Not streamed. These produce a whole artefact — a summary, a translation, a
  /// set of cards, a CSV — and a half-written one is not useful to look at. The
  /// progress callback reports the stages instead.
  Future<Result<AiTaskOutput>> run(
    AiDocument document,
    AiTaskRequest request, {
    JobProgressCallback? onProgress,
  });
}
