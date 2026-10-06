import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/isolate_runner.dart';
import '../../pdf_operations/domain/pdf_operation.dart';
import '../data/ai_api_client.dart';
import '../data/gateway_ai_repository.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_document.dart';
import '../domain/ai_repository.dart';
import '../domain/ai_task.dart';

// ---------------------------------------------------------------------------
// Services
// ---------------------------------------------------------------------------

final Provider<AiApiClient> aiApiClientProvider = Provider<AiApiClient>((
  Ref ref,
) {
  final AiApiClient client = AiApiClient();
  // Holds a connection pool, and an SSE response holds it open — disposing here
  // rather than leaking it for the life of the app, as Phase 8 does.
  ref.onDispose(client.close);
  return client;
}, name: 'aiApiClient');

final Provider<AiRepository> aiRepositoryProvider = Provider<AiRepository>(
  (Ref ref) => GatewayAiRepository(
    ref.watch(fileSystemServiceProvider),
    apiClient: ref.watch(aiApiClientProvider),
  ),
  name: 'aiRepository',
);

/// Whether this build has an AI gateway to talk to.
///
/// Depends on the *client* rather than the repository, and that is load-bearing
/// rather than tidiness: the repository needs `fileSystemServiceProvider`, which
/// only exists after bootstrap, so routing this question through it would make
/// merely *rendering* one of these five screens require a fully booted app. The
/// answer comes from compile-time configuration and should cost nothing to ask.
/// `conversionServiceAvailableProvider` and `backupAvailableProvider` are shaped
/// the same way for the same reason.
final Provider<bool> aiServiceAvailableProvider = Provider<bool>(
  (Ref ref) => ref.watch(aiApiClientProvider).isConfigured,
  name: 'aiServiceAvailable',
);

/// The `--dart-define` that would light these tools up, for the unavailable
/// screen to name.
const String aiConfigurationKey = 'AI_API_BASE_URL';

/// True when a base URL is compiled in. Kept beside the key so the two cannot
/// drift apart.
bool get isAiConfiguredAtBuildTime => AppConfig.aiApiBaseUrl.trim().isNotEmpty;

// ---------------------------------------------------------------------------
// Session state
// ---------------------------------------------------------------------------

/// Everything one AI screen is showing.
///
/// One immutable value rather than a scatter of flags. The distinction that
/// earns its keep is between [isPreparing] and the conversation's own busy
/// state: preparing happens once and blocks the whole screen, answering happens
/// per turn and must not.
@immutable
class AiSessionState {
  const AiSessionState({
    this.source,
    this.document,
    this.isPreparing = false,
    this.prepareFraction = 0,
    this.prepareLabel,
    this.conversation = AiConversation.empty,
    this.failure,
  });

  static const AiSessionState idle = AiSessionState();

  /// The document the user picked, before it has been sent anywhere.
  final SourceDocument? source;

  /// The prepared handle. Null until [prepare] succeeds.
  final AiDocument? document;

  final bool isPreparing;
  final double prepareFraction;
  final String? prepareLabel;

  final AiConversation conversation;

  /// A failure that stopped preparation. Per-turn failures live on the message.
  final Failure? failure;

  bool get hasSource => source != null;

  bool get isReady => document != null && !document!.isEffectivelyEmpty;

  /// True where the document was read successfully and turned out to hold no
  /// text — a scan. Not a failure; a different screen state that names OCR.
  bool get hasNoText => document != null && document!.isEffectivelyEmpty;

  bool get isBusy => isPreparing || conversation.isBusy;

  AiSessionState copyWith({
    SourceDocument? source,
    AiDocument? document,
    bool clearDocument = false,
    bool? isPreparing,
    double? prepareFraction,
    String? prepareLabel,
    AiConversation? conversation,
    Failure? failure,
    bool clearFailure = false,
  }) => AiSessionState(
    source: source ?? this.source,
    document: clearDocument ? null : (document ?? this.document),
    isPreparing: isPreparing ?? this.isPreparing,
    prepareFraction: prepareFraction ?? this.prepareFraction,
    prepareLabel: prepareLabel ?? this.prepareLabel,
    conversation: conversation ?? this.conversation,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

// ---------------------------------------------------------------------------
// Chat
// ---------------------------------------------------------------------------

/// Drives Chat with PDF.
///
/// **Prepare once, ask many.** The document is extracted and sent up on the
/// first question and never again; every turn after refers to the handle. That
/// is what makes a follow-up cheap — see [AiDocument] for why the protocol is
/// shaped this way.
///
/// **A failed turn keeps its text.** When a stream dies partway, the half-written
/// answer stays on screen with the failure attached rather than vanishing.
/// Someone who watched two paragraphs arrive should not be left with a snackbar
/// and an empty bubble.
///
/// **A refusal is not a failure.** It ends the turn, is labelled as a decision,
/// and offers no retry — pressing "try again" on a refusal only spends the
/// user's allowance to be told no twice.
class AiChatController extends Notifier<AiSessionState> {
  @override
  AiSessionState build() {
    ref.onDispose(_cancel);
    return AiSessionState.idle;
  }

  /// The answer in flight.
  ///
  /// The lint wants `cancel` called in the function that opened it, which a
  /// subscription outliving a method by design cannot satisfy. It is cancelled
  /// in `_cancel()` — before every new question, by `stop()`, and from the
  /// `ref.onDispose` registered in `build()` above.
  // ignore: cancel_subscriptions
  StreamSubscription<AiChunk>? _subscription;

  /// Guards against a stream from a superseded question writing over the
  /// current one — the same generation counter the batch and backup runners use.
  int _generation = 0;

  AiRepository get _repository => ref.read(aiRepositoryProvider);

  /// Points the screen at a document. Does not send anything yet.
  void setSource(SourceDocument? source) {
    _cancel();
    _generation++;
    state = AiSessionState(source: source);
  }

  /// Discards the thread, keeping the prepared document.
  ///
  /// Cheap on purpose: the handle survives, so starting over costs no upload.
  void clearConversation() {
    if (state.conversation.isBusy) return;
    _generation++;
    state = state.copyWith(
      conversation: AiConversation.empty,
      clearFailure: true,
    );
  }

  /// Extracts the document's text and sends it up.
  ///
  /// Safe to call when a handle already exists — it returns immediately rather
  /// than re-uploading, which is what lets the ask path call it unconditionally.
  Future<bool> prepare() async {
    final SourceDocument? source = state.source;
    if (source == null || state.isPreparing) return false;
    if (state.document != null && !state.document!.isEffectivelyEmpty) {
      return true;
    }

    final int generation = ++_generation;
    state = state.copyWith(
      isPreparing: true,
      prepareFraction: 0,
      prepareLabel: 'Reading the document',
      clearFailure: true,
      clearDocument: true,
    );

    final Result<AiDocument> result = await _repository.prepare(
      source,
      onProgress: (JobProgress progress) {
        if (generation != _generation) return;
        state = state.copyWith(
          prepareFraction: progress.isIndeterminate
              ? state.prepareFraction
              : progress.fraction.clamp(0.0, 1.0),
          prepareLabel: progress.label,
        );
      },
    );

    if (generation != _generation) return false;

    return result.fold(
      onSuccess: (AiDocument document) {
        state = state.copyWith(
          document: document,
          isPreparing: false,
          prepareFraction: 1,
        );
        return !document.isEffectivelyEmpty;
      },
      onFailure: (Failure failure) {
        state = state.copyWith(isPreparing: false, failure: failure);
        return false;
      },
    );
  }

  /// Asks a question and streams the answer into the thread.
  Future<void> ask(String question) async {
    final String text = question.trim();
    if (text.isEmpty || state.conversation.isBusy) return;

    if (!await prepare()) return;
    final AiDocument? document = state.document;
    if (document == null) return;

    final int generation = ++_generation;

    // The question and an empty answer go on together, so the thread scrolls to
    // a bubble that is visibly waiting rather than to nothing.
    state = state.copyWith(
      conversation: state.conversation
          .withAppended(AiMessage.user(text))
          .withAppended(
            const AiMessage(
              role: AiRole.assistant,
              text: '',
              isStreaming: true,
            ),
          )
          .copyWith(isAwaitingReply: true, clearFailure: true),
    );

    await _cancel();

    final Completer<void> completed = Completer<void>();

    _subscription = _repository
        .ask(
          document,
          text,
          // The pair just appended is not history — the question is sent as
          // the question, and the empty placeholder is not a turn at all.
          history: state.conversation.messages
              .take(state.conversation.messages.length - 2)
              .toList(growable: false),
        )
        .listen(
          (AiChunk chunk) {
            if (generation != _generation) return;
            _apply(chunk);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (generation != _generation) return;
            _finish(
              failure: error is Failure
                  ? error
                  : UnknownFailure(cause: error, stackTrace: stackTrace),
            );
            if (!completed.isCompleted) completed.complete();
          },
          onDone: () {
            if (generation == _generation) _finish();
            if (!completed.isCompleted) completed.complete();
          },
          cancelOnError: true,
        );

    await completed.future;
  }

  /// Stops the answer in flight, keeping what has arrived.
  Future<void> stop() async {
    if (!state.conversation.isBusy) return;
    _generation++;
    await _cancel();
    _finish();
  }

  void _apply(AiChunk chunk) {
    final AiMessage? last = state.conversation.last;
    if (last == null || last.isUser) return;

    switch (chunk) {
      case AiTextChunk(:final String text):
        state = state.copyWith(
          conversation: state.conversation
              .withLastReplaced(last.appending(text))
              .copyWith(isAwaitingReply: false),
        );

      case AiCitationsChunk(:final List<AiCitation> citations):
        state = state.copyWith(
          conversation: state.conversation.withLastReplaced(
            last.copyWith(
              citations: <AiCitation>[...last.citations, ...citations],
            ),
          ),
        );

      case AiRefusalChunk(:final String reason):
        _finish(refusalReason: reason);

      case AiDoneChunk():
        _finish();
    }
  }

  /// Closes out the answer in flight.
  void _finish({Failure? failure, String? refusalReason}) {
    final AiMessage? last = state.conversation.last;
    if (last == null || last.isUser || !last.isStreaming) {
      state = state.copyWith(
        conversation: state.conversation.copyWith(isAwaitingReply: false),
      );
      return;
    }

    if (failure != null) {
      AppLogger.warn('AI answer failed: ${failure.message}');
    }

    state = state.copyWith(
      conversation: state.conversation
          .withLastReplaced(
            last.copyWith(
              isStreaming: false,
              failure: failure,
              refusalReason: refusalReason,
            ),
          )
          .copyWith(isAwaitingReply: false),
    );
  }

  Future<void> _cancel() async {
    final StreamSubscription<AiChunk>? subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }
}

final NotifierProvider<AiChatController, AiSessionState> aiChatProvider =
    NotifierProvider<AiChatController, AiSessionState>(
      AiChatController.new,
      name: 'aiChat',
    );

// ---------------------------------------------------------------------------
// Non-conversational tasks
// ---------------------------------------------------------------------------

/// What one run of Summarise, Translate, Quiz or Extract Tables produced.
@immutable
class AiTaskState {
  const AiTaskState({
    this.session = AiSessionState.idle,
    this.request,
    this.isRunning = false,
    this.output,
    this.failure,
  });

  static const AiTaskState idle = AiTaskState();

  final AiSessionState session;

  /// The options the run was started with.
  final AiTaskRequest? request;

  final bool isRunning;
  final AiTaskOutput? output;
  final Failure? failure;

  bool get isBusy => isRunning || session.isPreparing;

  bool get hasFinished => output != null;

  AiTaskState copyWith({
    AiSessionState? session,
    AiTaskRequest? request,
    bool? isRunning,
    AiTaskOutput? output,
    bool clearOutput = false,
    Failure? failure,
    bool clearFailure = false,
  }) => AiTaskState(
    session: session ?? this.session,
    request: request ?? this.request,
    isRunning: isRunning ?? this.isRunning,
    output: clearOutput ? null : (output ?? this.output),
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Drives the four tools that answer once rather than converse.
///
/// Shares [AiChatController]'s preparation path deliberately: extraction and
/// upload are identical work, and two implementations of it would eventually
/// disagree about whether a scan is an error.
class AiTaskController extends Notifier<AiTaskState> {
  @override
  AiTaskState build() => AiTaskState.idle;

  int _generation = 0;

  AiRepository get _repository => ref.read(aiRepositoryProvider);

  void setSource(SourceDocument? source) {
    _generation++;
    state = AiTaskState(session: AiSessionState(source: source));
  }

  /// Discards a finished run, keeping the prepared document.
  void clearResult() {
    if (state.isBusy) return;
    state = state.copyWith(clearOutput: true, clearFailure: true);
  }

  Future<void> run(AiTaskRequest request) async {
    if (state.isBusy) return;
    final SourceDocument? source = state.session.source;
    if (source == null) return;

    final int generation = ++_generation;
    state = state.copyWith(
      request: request,
      isRunning: true,
      clearOutput: true,
      clearFailure: true,
    );

    final AiDocument? document = await _prepared(generation, source);
    if (generation != _generation) return;

    if (document == null) {
      state = state.copyWith(isRunning: false);
      return;
    }

    final Result<AiTaskOutput> result = await _repository.run(
      document,
      request,
      onProgress: (JobProgress progress) {
        if (generation != _generation) return;
        state = state.copyWith(
          session: state.session.copyWith(prepareLabel: progress.label),
        );
      },
    );

    if (generation != _generation) return;

    state = result.fold(
      onSuccess: (AiTaskOutput output) =>
          state.copyWith(isRunning: false, output: output),
      onFailure: (Failure failure) =>
          state.copyWith(isRunning: false, failure: failure),
    );
  }

  /// Returns the handle, preparing it first if this is the first run.
  Future<AiDocument?> _prepared(int generation, SourceDocument source) async {
    final AiDocument? existing = state.session.document;
    if (existing != null && !existing.isEffectivelyEmpty) return existing;

    state = state.copyWith(
      session: state.session.copyWith(
        isPreparing: true,
        prepareFraction: 0,
        prepareLabel: 'Reading the document',
      ),
    );

    final Result<AiDocument> result = await _repository.prepare(
      source,
      onProgress: (JobProgress progress) {
        if (generation != _generation) return;
        state = state.copyWith(
          session: state.session.copyWith(
            prepareFraction: progress.isIndeterminate
                ? state.session.prepareFraction
                : progress.fraction.clamp(0.0, 1.0),
            prepareLabel: progress.label,
          ),
        );
      },
    );

    if (generation != _generation) return null;

    return result.fold(
      onSuccess: (AiDocument document) {
        state = state.copyWith(
          session: state.session.copyWith(
            document: document,
            isPreparing: false,
            prepareFraction: 1,
          ),
        );
        // A scan is not an error, but it is not something to run a task
        // against either — the screen shows the OCR prompt instead.
        return document.isEffectivelyEmpty ? null : document;
      },
      onFailure: (Failure failure) {
        state = state.copyWith(
          session: state.session.copyWith(isPreparing: false, failure: failure),
          failure: failure,
        );
        return null;
      },
    );
  }
}

final NotifierProvider<AiTaskController, AiTaskState> aiTaskProvider =
    NotifierProvider<AiTaskController, AiTaskState>(
      AiTaskController.new,
      name: 'aiTask',
    );
