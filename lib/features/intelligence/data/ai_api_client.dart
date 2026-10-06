import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/ai_conversation.dart';
import '../domain/ai_document.dart';
import '../domain/ai_task.dart';

/// What a finished non-conversational task returned.
///
/// The wire shape, before the repository turns it into files and notes.
class AiTaskResponse {
  const AiTaskResponse({
    this.text = '',
    this.citations = const <AiCitation>[],
    this.artefacts = const <AiArtefact>[],
    this.refusalReason,
    this.note,
  });

  final String text;
  final List<AiCitation> citations;

  /// Files the gateway produced — CSVs for a table extraction.
  final List<AiArtefact> artefacts;

  final String? refusalReason;
  final String? note;

  bool get wasRefused => refusalReason != null;
}

/// One file the gateway generated, inline.
///
/// Inline rather than a download URL. These are small — a CSV of a table is
/// kilobytes — and a second round trip per file would double the latency of the
/// tool for no benefit. The Phase 8 client downloads by URL because a converted
/// deck is tens of megabytes; this one does not, for the opposite reason.
class AiArtefact {
  const AiArtefact({required this.fileName, required this.content});

  final String fileName;
  final String content;
}

/// Talks to the AI gateway.
///
/// **Why a gateway and not the model API directly.** Putting a model API key in
/// a mobile binary puts it in everyone's hands: an APK is a zip, and a key
/// extracted from one spends the developer's money until it is rotated. It would
/// also make the premium gate client-side, which is to say not a gate. So the app
/// holds no key, and the service it talks to decides both what the model is asked
/// and whether this user is entitled to ask it.
///
/// **Text goes up; the PDF does not.** Extraction runs on the device with the
/// Phase 8 engine. The model needs words, and a PDF is mostly not words — fonts,
/// images and layout tables would be megabytes of upload nobody reads. Sending
/// only the text also means an embedded photograph in a report never leaves the
/// phone.
///
/// **Two protocols, because there are two shapes of work.** A chat answer is
/// streamed, because the first token lands in about a second and the last one can
/// be a minute later — a spinner across that gap is indistinguishable from a
/// hang. A summary or a translation is awaited, because a half-written one is not
/// something to look at.
class AiApiClient {
  AiApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (baseUrl ?? AppConfig.aiApiBaseUrl).trim();

  final http.Client _client;
  final String _baseUrl;

  /// Holds the document's text going up.
  static const Duration prepareTimeout = Duration(minutes: 3);

  /// How long to wait for the *first* streamed token.
  ///
  /// Bounded separately from the stream as a whole: a gateway that accepts the
  /// request and then says nothing is the failure this catches, and it must not
  /// be confused with a long answer that is arriving normally.
  static const Duration firstTokenTimeout = Duration(seconds: 45);

  /// How long a gap between tokens may be before the stream is presumed dead.
  static const Duration idleTimeout = Duration(seconds: 60);

  /// Whole-request ceiling for a non-streamed task.
  static const Duration taskTimeout = Duration(minutes: 10);

  /// False when the build ships without a gateway it will talk to.
  ///
  /// A base URL that is present but not HTTPS counts as absent — see
  /// [AppConfig.isAcceptableGatewayUrl]. What goes up this connection is the
  /// document's text, which is the whole document as far as anyone reading the
  /// wire is concerned.
  bool get isConfigured => AppConfig.isAcceptableGatewayUrl(_baseUrl);

  void close() => _client.close();

  // ---------------------------------------------------------------------------
  // Preparation
  // ---------------------------------------------------------------------------

  /// Sends the document's text up and returns the handle to ask against.
  Future<AiDocument> prepare({
    required String text,
    required String fileName,
    required String contentHash,
    required int pageCount,
  }) async {
    _requireConfigured();

    final http.Response response = await _post('documents', <String, dynamic>{
      'content_hash': contentHash,
      'file_name': fileName,
      'page_count': pageCount,
      'text': text,
    }, timeout: prepareTimeout);

    _throwUnlessOk(response, 'prepare');

    return documentFromJson(
      _decodeJson(response.body),
      contentHash: contentHash,
      fileName: fileName,
      pageCount: pageCount,
      characterCount: text.length,
    );
  }

  // ---------------------------------------------------------------------------
  // Chat
  // ---------------------------------------------------------------------------

  /// Streams an answer to [question].
  ///
  /// The stream carries a [Failure] as an error rather than throwing, so a
  /// caller that has already rendered half an answer keeps it. It closes after
  /// an [AiDoneChunk] or an [AiRefusalChunk] — both terminal, only one of them a
  /// problem.
  Stream<AiChunk> streamChat({
    required String handle,
    required String question,
    List<AiMessage> history = const <AiMessage>[],
  }) async* {
    _requireConfigured();

    final http.Request request = http.Request('POST', _endpoint('chat'))
      ..headers.addAll(<String, String>{
        ..._headers,
        'Content-Type': 'application/json',
        // Says what the client can parse. A gateway that would otherwise buffer
        // and answer in one piece has no way to know otherwise.
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode(<String, dynamic>{
        'document': handle,
        'question': question,
        'stream': true,
        'history': <Map<String, String>>[
          for (final AiMessage message in history)
            if (!message.hasFailed && !message.wasRefused)
              <String, String>{
                'role': message.isUser ? 'user' : 'assistant',
                'content': message.text,
              },
        ],
      });

    http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(firstTokenTimeout);
    } on TimeoutException catch (error, stackTrace) {
      throw _timeout(error, stackTrace);
    } on SocketException catch (error, stackTrace) {
      throw NetworkFailure(cause: error, stackTrace: stackTrace);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // The body of an error response is small and is JSON, not events — read
      // it whole so the user gets the gateway's own explanation.
      final String body = await response.stream.bytesToString().timeout(
        const Duration(seconds: 10),
        onTimeout: () => '',
      );
      throw _httpFailure(
        response.statusCode,
        'chat',
        detail: _messageFrom(body),
      );
    }

    yield* _decodeEvents(response.stream);
  }

  /// Turns a byte stream of Server-Sent Events into chunks.
  ///
  /// Split out and fed only a stream so it can be tested against recorded
  /// payloads without a server — the same seam `ConversionApiClient.jobFromJson`
  /// provides, and it matters more here: SSE framing is the part most likely to
  /// break on a gateway that batches differently than expected.
  Stream<AiChunk> _decodeEvents(Stream<List<int>> byteStream) async* {
    final Stream<String> lines = byteStream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        // Applies between *lines*, so it bounds the gap between tokens rather
        // than the length of the answer. A forty-minute reply is fine; a
        // forty-second silence is not.
        .timeout(
          idleTimeout,
          onTimeout: (EventSink<String> sink) => sink.addError(
            const NetworkFailure(
              message:
                  'The answer stopped arriving partway through. What is on '
                  'screen is what came before it stopped.',
              code: 'ai_stream_stalled',
            ),
          ),
        );

    await for (final String line in lines) {
      // An SSE stream carries `event:` and `id:` lines and blank separators too;
      // only `data:` carries a payload, and everything else is skipped rather
      // than treated as malformed.
      if (!line.startsWith('data:')) continue;

      final String payload = line.substring(5).trim();
      if (payload.isEmpty) continue;

      // The conventional end-of-stream sentinel. Accepted alongside a typed
      // done event because gateways send one or the other and a client that
      // handles only one hangs on the other.
      if (payload == '[DONE]') {
        yield const AiDoneChunk();
        return;
      }

      final AiChunk? chunk = chunkFromLine(payload);
      if (chunk == null) continue;

      yield chunk;
      if (chunk is AiDoneChunk || chunk is AiRefusalChunk) return;
    }

    // The stream ended without saying so. Treated as a normal finish: the answer
    // is complete as far as anyone can tell, and inventing a failure here would
    // put an error under a perfectly good reply.
    yield const AiDoneChunk();
  }

  // ---------------------------------------------------------------------------
  // Tasks
  // ---------------------------------------------------------------------------

  /// Runs one of the four non-conversational tasks.
  Future<AiTaskResponse> runTask({
    required String handle,
    required AiTaskRequest request,
  }) async {
    _requireConfigured();

    final http.Response response = await _post(
      request.task.endpoint,
      <String, dynamic>{'document': handle, ...request.options},
      timeout: taskTimeout,
    );

    _throwUnlessOk(response, request.task.endpoint);
    return taskResponseFromJson(_decodeJson(response.body));
  }

  // ---------------------------------------------------------------------------
  // Parsing
  // ---------------------------------------------------------------------------

  /// Reads one SSE `data:` payload, or null when it carries nothing usable.
  ///
  /// Tolerant of two framings by design. A gateway that proxies the model API
  /// closely emits `content_block_delta` envelopes; one that defines its own
  /// protocol emits a flat `text_delta`. Both are real choices a service might
  /// make, and a client that breaks on the other is a client that breaks on a
  /// deploy it should have survived.
  static AiChunk? chunkFromLine(String payload) {
    final Object? decoded = _tryDecode(payload);
    if (decoded is! Map<String, dynamic>) return null;

    final String type = switch (decoded['type']) {
      final String s => s,
      _ => '',
    };

    // A refusal is checked before anything else. It can arrive alongside a
    // partial answer, and treating it as a terminal decision rather than as the
    // end of a successful reply is the whole reason it is a distinct chunk.
    final String? refusal = _refusalFrom(decoded);
    if (refusal != null) return AiRefusalChunk(refusal);

    if (type == 'done' || type == 'message_stop') return const AiDoneChunk();

    final List<AiCitation> citations = _citationsFrom(decoded);
    if (citations.isNotEmpty) return AiCitationsChunk(citations);

    final String? text = _textFrom(decoded);
    if (text != null && text.isNotEmpty) return AiTextChunk(text);

    return null;
  }

  /// Reads the prepare response.
  ///
  /// The handle is the only field the gateway must supply; everything else is
  /// what the client already knew and is carried through so the caller does not
  /// have to re-thread it.
  static AiDocument documentFromJson(
    Map<String, dynamic> json, {
    required String contentHash,
    required String fileName,
    required int pageCount,
    required int characterCount,
  }) {
    final Object? handle = json['handle'] ?? json['document_id'] ?? json['id'];

    if (handle is! String || handle.trim().isEmpty) {
      throw const NetworkFailure(
        message:
            'The service accepted the document but did not say how to ask '
            'about it. Please try again.',
        code: 'ai_no_handle',
      );
    }

    final Object? expiry = json['expires_at'] ?? json['expiresAt'];

    return AiDocument(
      handle: handle.trim(),
      contentHash: contentHash,
      fileName: fileName,
      pageCount: pageCount,
      characterCount: characterCount,
      expiresAt: expiry is String ? DateTime.tryParse(expiry)?.toLocal() : null,
    );
  }

  /// Reads a finished task response.
  static AiTaskResponse taskResponseFromJson(Map<String, dynamic> json) {
    final String? refusal = _refusalFrom(json);
    if (refusal != null) return AiTaskResponse(refusalReason: refusal);

    final Object? rawFiles = json['files'] ?? json['artefacts'];
    final List<AiArtefact> artefacts = <AiArtefact>[
      if (rawFiles is List<dynamic>)
        for (final Object? raw in rawFiles)
          if (raw is Map<String, dynamic>)
            if (_artefactFrom(raw) case final AiArtefact artefact) artefact,
    ];

    return AiTaskResponse(
      text: _textFrom(json) ?? '',
      citations: _citationsFrom(json),
      artefacts: artefacts,
      note: switch (json['note']) {
        final String s when s.trim().isNotEmpty => s.trim(),
        _ => null,
      },
    );
  }

  static AiArtefact? _artefactFrom(Map<String, dynamic> json) {
    final Object? content = json['content'] ?? json['data'];
    if (content is! String || content.isEmpty) return null;

    final Object? name = json['file_name'] ?? json['fileName'] ?? json['name'];

    return AiArtefact(
      fileName: name is String && name.trim().isNotEmpty
          ? name.trim()
          : 'table.csv',
      content: content,
    );
  }

  /// Pulls answer text out of either framing.
  static String? _textFrom(Map<String, dynamic> json) {
    // Flat: {"type": "text_delta", "text": "..."}
    final Object? direct = json['text'] ?? json['content'] ?? json['answer'];
    if (direct is String) return direct;

    // Nested: {"type": "content_block_delta", "delta": {"text": "..."}}
    final Object? delta = json['delta'];
    if (delta is Map<String, dynamic>) {
      final Object? nested = delta['text'];
      if (nested is String) return nested;
    }

    return null;
  }

  static List<AiCitation> _citationsFrom(Map<String, dynamic> json) {
    final Object? raw = json['citations'];
    if (raw is! List<dynamic>) return const <AiCitation>[];

    return <AiCitation>[
      for (final Object? entry in raw)
        if (entry is Map<String, dynamic>)
          // A citation with no readable page is dropped rather than shown
          // pointing nowhere — see `AiCitation.fromJson`.
          if (AiCitation.fromJson(entry) case final AiCitation citation)
            citation,
    ];
  }

  /// The model declined, in any of the shapes that says so.
  static String? _refusalFrom(Map<String, dynamic> json) {
    final Object? stop = json['stop_reason'] ?? json['stopReason'];
    final bool refused =
        json['type'] == 'refusal' || (stop is String && stop == 'refusal');
    if (!refused) return null;

    final Object? details = json['stop_details'] ?? json['refusal'];
    final Object? explanation = details is Map<String, dynamic>
        ? (details['explanation'] ?? details['category'])
        : (json['reason'] ?? json['message']);

    return explanation is String && explanation.trim().isNotEmpty
        ? explanation.trim()
        : 'The model declined to answer this one.';
  }

  // ---------------------------------------------------------------------------
  // Plumbing
  // ---------------------------------------------------------------------------

  Map<String, String> get _headers => <String, String>{
    'Accept': 'application/json',
    // Names the client and the build for a service operator reading their logs.
    // No user or device identifier.
    'User-Agent': 'PdfMagicStudio/${AppConfig.flavor.name}',
  };

  Uri _endpoint(String path) =>
      Uri.parse('${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/$path');

  void _requireConfigured() {
    if (isConfigured) return;
    throw const NetworkFailure(
      message:
          'This build has no AI service configured, so these tools are '
          'unavailable. Everything else here runs on this device.',
      code: 'ai_unconfigured',
    );
  }

  Future<http.Response> _post(
    String path,
    Map<String, dynamic> body, {
    required Duration timeout,
  }) async {
    try {
      return await _client
          .post(
            _endpoint(path),
            headers: <String, String>{
              ..._headers,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on Failure {
      rethrow;
    } on TimeoutException catch (error, stackTrace) {
      throw _timeout(error, stackTrace);
    } on SocketException catch (error, stackTrace) {
      throw NetworkFailure(cause: error, stackTrace: stackTrace);
    }
  }

  static NetworkFailure _timeout(Object error, StackTrace stackTrace) =>
      NetworkFailure(
        message: 'The AI service took too long to answer. Please try again.',
        code: 'ai_timeout',
        cause: error,
        stackTrace: stackTrace,
      );

  void _throwUnlessOk(http.Response response, String stage) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw _httpFailure(
      response.statusCode,
      stage,
      detail: _messageFrom(response.body),
    );
  }

  /// Maps a status onto the failure the user should see.
  ///
  /// The distinctions that matter to someone holding a phone: they are out of
  /// allowance, the document is too big, the handle has lapsed and the fix is to
  /// reopen it, or the service is having a bad day and the right move is to
  /// wait.
  Failure _httpFailure(int status, String stage, {String? detail}) {
    if (status == 401 || status == 403) {
      return const AuthFailure(
        message:
            'The AI service refused this request. Sign in again and retry.',
        code: 'ai_unauthorised',
      );
    }
    if (status == 402 || status == 429) {
      return const PremiumRequiredFailure(
        message:
            'You have used up the AI requests included with your plan. They '
            'reset shortly, or Pro raises the limit.',
        code: 'ai_quota',
      );
    }
    if (status == 404 || status == 410) {
      // The handle expired. Recoverable, and the recovery is automatic — the
      // controller re-prepares rather than making the user work it out.
      return const ValidationFailure(
        message:
            'The service is no longer holding this document. Reopening it will '
            'send it again.',
        code: 'ai_handle_expired',
      );
    }
    if (status == 413) {
      return const ValidationFailure(
        message:
            'That document holds more text than the AI service accepts. '
            'Splitting it first will get it through.',
        code: 'ai_too_large',
      );
    }
    if (status >= 500) {
      return const NetworkFailure(
        message:
            'The AI service is having trouble. Please try again in a few '
            'minutes.',
        code: 'ai_server_error',
      );
    }

    AppLogger.warn('AI $stage failed with HTTP $status');
    return NetworkFailure(
      message: detail?.isNotEmpty ?? false
          ? detail!
          : 'The AI service could not complete that request.',
      code: 'ai_http_$status',
    );
  }

  Map<String, dynamic> _decodeJson(String body) {
    final Object? decoded = _tryDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;

    // A service that answers a JSON endpoint with HTML is almost always a
    // captive portal or a proxy error page, and neither is an answer.
    throw const NetworkFailure(
      message:
          'The AI service sent something this app could not read. If you are '
          'on a public network, check that you are signed in to it.',
      code: 'ai_bad_response',
    );
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// The gateway's own message, when there is one short enough to quote.
  ///
  /// A stack trace or a wall of text is not a message, and putting one in a
  /// snackbar tells the user nothing while looking like a crash.
  static String? _messageFrom(String body) {
    final Object? decoded = _tryDecode(body);
    if (decoded is! Map<String, dynamic>) return null;

    final Object? message =
        decoded['message'] ?? decoded['error'] ?? decoded['detail'];
    if (message is! String) return null;

    final String text = message.trim();
    if (text.isEmpty || text.length > 200 || text.contains('\n')) return null;
    if (RegExp(
      r'(Exception|Error|Traceback|\bat [a-z]+\.[a-z]+\.)',
    ).hasMatch(text)) {
      return null;
    }
    return text;
  }
}
