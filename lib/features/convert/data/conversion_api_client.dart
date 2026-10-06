import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../../core/config/app_config.dart';
import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/isolate_runner.dart';
import '../domain/conversion.dart';

/// Talks to the conversion service that performs the four Office conversions.
///
/// **Why these four are not on-device.** Every other tool in this app runs
/// locally, and that is a deliberate property rather than an accident of what was
/// easy. These four are the exception because rebuilding an editable Word
/// document from a page of positioned glyphs is layout *reconstruction* — the
/// inverse of rendering — and doing it well needs the kind of large native engine
/// that does not ship inside a phone app. A version that ran locally would
/// produce a file the user had to rebuild by hand, which is not a conversion.
///
/// **The protocol, and why it is polled.** Upload, then poll, then download. A
/// single request that blocks until the file is ready would be simpler and is
/// wrong: a 200-page document takes longer than every mobile network's idle
/// timeout, so the connection dies and the work is lost. Polling costs a request
/// every couple of seconds and survives the phone changing networks mid-job.
///
/// **What it never does.** It does not retry a failed conversion automatically —
/// a document that crashed the service will crash it again, and three attempts
/// only means the user waits three times as long to hear so. It does not upload
/// anything the user did not choose. It sends no identifiers of its own.
class ConversionApiClient {
  ConversionApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (baseUrl ?? AppConfig.conversionApiBaseUrl).trim();

  final http.Client _client;
  final String _baseUrl;

  /// How long to wait for the upload to be accepted.
  ///
  /// Generous, because this window contains the whole file going up a mobile
  /// connection — not just a handshake.
  static const Duration uploadTimeout = Duration(minutes: 5);

  /// Per-request timeout for a status poll and for the download.
  static const Duration requestTimeout = Duration(seconds: 30);

  /// Gap between polls.
  ///
  /// Two seconds is short enough that a quick conversion feels immediate and long
  /// enough that a slow one does not cost hundreds of requests.
  static const Duration pollInterval = Duration(seconds: 2);

  /// Total time a job may take before the client stops waiting.
  ///
  /// The service is not asked to cancel: it may well finish, and it has no idea
  /// this client gave up. What this bounds is how long the user stares at a
  /// progress bar before being told plainly that it did not finish.
  static const Duration overallTimeout = Duration(minutes: 15);

  /// False when the build ships without a conversion service it will talk to.
  ///
  /// "Will", not "can": a base URL that is present but not HTTPS is treated
  /// exactly like an absent one. See [AppConfig.isAcceptableGatewayUrl] — the
  /// whole point of this client is that it sends the user's document somewhere,
  /// and doing that over plain HTTP because a define was mistyped is worse than
  /// the feature being unavailable.
  bool get isConfigured => AppConfig.isAcceptableGatewayUrl(_baseUrl);

  void close() => _client.close();

  /// Runs one conversion end to end and writes the result to [target].
  ///
  /// Throws a [Failure] — never a raw exception — so the repository can pass it
  /// straight through. The three stages own three slices of the progress bar:
  /// upload takes the first 40%, the wait takes the middle 50%, and the download
  /// takes the last 10%. Those proportions are guesses, and they are honest
  /// guesses: the alternative is a bar that reaches 95% during the upload and
  /// then sits there for a minute.
  Future<void> convert({
    required File source,
    required OfficeConversion conversion,
    required File target,
    void Function(JobProgress progress)? onProgress,
  }) async {
    if (!isConfigured) {
      throw const NetworkFailure(
        message:
            'This build has no conversion service configured, so the Office '
            'conversions are unavailable. Everything else here runs on this '
            'device.',
        code: 'conversion_unconfigured',
      );
    }

    onProgress?.call(
      const JobProgress(fraction: 0.02, label: 'Uploading the document'),
    );

    final ConversionJob submitted = await _submit(source, conversion);

    if (submitted.stage == ConversionStage.failed) {
      throw _serviceFailure(submitted.message);
    }

    onProgress?.call(const JobProgress(fraction: 0.4, label: 'Converting'));

    final ConversionJob finished = submitted.isDownloadable
        ? submitted
        : await _awaitCompletion(submitted, conversion, onProgress: onProgress);

    if (!finished.isDownloadable) {
      throw _serviceFailure(finished.message);
    }

    onProgress?.call(
      const JobProgress(fraction: 0.9, label: 'Downloading the result'),
    );

    await _download(finished.downloadUrl!, target);
  }

  // -------------------------------------------------------------------------
  // Stages
  // -------------------------------------------------------------------------

  /// Uploads the file and returns the job the service created for it.
  ///
  /// A service that converts quickly may answer the upload with a finished job
  /// and a download URL rather than a queued one, so the result is parsed the
  /// same way a poll response is instead of assuming it is pending.
  Future<ConversionJob> _submit(
    File source,
    OfficeConversion conversion,
  ) async {
    final http.MultipartRequest
    request = http.MultipartRequest('POST', _endpoint(conversion.endpoint))
      ..headers.addAll(_headers)
      ..files.add(
        // No explicit content type. Setting one needs `MediaType` from
        // `http_parser`, which this app does not depend on directly, and the
        // service has both the filename and the two fields below to work
        // from — more than a MIME header would tell it.
        await http.MultipartFile.fromPath(
          'file',
          source.path,
          filename: p.basename(source.path),
        ),
      )
      ..fields['target'] = conversion.outputExtension
      ..fields['source'] = p
          .extension(source.path)
          .replaceFirst('.', '')
          .toLowerCase();

    final http.Response response = await _send(request, uploadTimeout);
    _throwUnlessOk(response, 'upload');

    final Map<String, dynamic> body = _decodeJson(response.body);
    final ConversionJob job = _jobFrom(body);

    if (job.id.isEmpty && !job.isDownloadable) {
      throw const NetworkFailure(
        message:
            'The conversion service accepted the file but did not say what it '
            'was doing with it. Please try again.',
        code: 'conversion_no_job_id',
      );
    }

    return job;
  }

  /// Polls until the job is terminal, the overall deadline passes, or the poll
  /// itself fails.
  ///
  /// A transient poll failure is *tolerated* — one dropped request on a train
  /// should not discard a conversion that is still running — but only up to
  /// [_maxConsecutivePollFailures], after which the service is genuinely
  /// unreachable and saying so beats polling a dead host for fifteen minutes.
  Future<ConversionJob> _awaitCompletion(
    ConversionJob job,
    OfficeConversion conversion, {
    void Function(JobProgress progress)? onProgress,
  }) async {
    final DateTime deadline = DateTime.now().add(overallTimeout);
    ConversionJob latest = job;
    int consecutiveFailures = 0;

    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(pollInterval);

      try {
        latest = await _poll(job.id);
        consecutiveFailures = 0;
      } catch (error) {
        consecutiveFailures++;
        AppLogger.debug(
          'Conversion poll ${job.id} failed '
          '($consecutiveFailures/$_maxConsecutivePollFailures)',
          data: error,
        );
        if (consecutiveFailures >= _maxConsecutivePollFailures) {
          throw error is Failure
              ? error
              : const NetworkFailure(
                  message:
                      'The conversion service stopped responding while your '
                      'document was being converted.',
                  code: 'conversion_poll_lost',
                );
        }
        continue;
      }

      onProgress?.call(
        JobProgress(
          // Mapped into the middle slice of the bar. Where the service reports no
          // fraction the bar is left indeterminate rather than invented — a bar
          // that creeps on a timer is a lie about progress.
          fraction: latest.progress == null
              ? -1
              : 0.4 + latest.progress!.clamp(0.0, 1.0) * 0.5,
          label: switch (latest.stage) {
            ConversionStage.queued => 'Waiting for a slot',
            _ => 'Converting to ${conversion.label}',
          },
        ),
      );

      if (latest.isTerminal) return latest;
    }

    throw const NetworkFailure(
      message:
          'The conversion did not finish in time. It may still complete on the '
          'server — try again in a few minutes.',
      code: 'conversion_timeout',
    );
  }

  static const int _maxConsecutivePollFailures = 4;

  Future<ConversionJob> _poll(String jobId) async {
    final http.Response response = await _client
        .get(_endpoint('jobs/$jobId'), headers: _headers)
        .timeout(requestTimeout);

    _throwUnlessOk(response, 'status');
    return _jobFrom(_decodeJson(response.body), fallbackId: jobId);
  }

  /// Streams the finished file to [target].
  ///
  /// Streamed rather than buffered because a converted deck can be tens of
  /// megabytes and holding one whole in memory on a phone alongside the source is
  /// how a conversion ends in an out-of-memory kill.
  ///
  /// The partial file is deleted on failure. A truncated `.docx` that opens to an
  /// error is worse than no file, because the user has to work out which it is.
  Future<void> _download(String url, File target) async {
    final Uri uri = _resolve(url);
    final http.Request request = http.Request('GET', uri)
      ..headers.addAll(_headers);

    IOSink? sink;
    try {
      final http.StreamedResponse response = await _client
          .send(request)
          .timeout(requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _httpFailure(response.statusCode, 'download');
      }

      target.parent.createSync(recursive: true);
      sink = target.openWrite();
      await response.stream.pipe(sink);
      sink = null;
    } catch (error) {
      await sink?.close();
      try {
        if (target.existsSync()) target.deleteSync();
      } catch (_) {
        // A leftover file is a smaller problem than masking the failure.
      }
      if (error is Failure) rethrow;
      throw NetworkFailure(
        message:
            'The converted file could not be downloaded. Check your connection '
            'and try again.',
        code: 'conversion_download',
        cause: error,
      );
    }

    if (!target.existsSync() || target.lengthSync() == 0) {
      throw const NetworkFailure(
        message: 'The conversion service returned an empty file.',
        code: 'conversion_empty',
      );
    }
  }

  // -------------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------------

  Map<String, String> get _headers => <String, String>{
    'Accept': 'application/json',
    // Named so a service operator reading their logs can tell which client and
    // which build a request came from. No user or device identifier.
    'User-Agent': 'PdfMagicStudio/${AppConfig.flavor.name}',
  };

  Uri _endpoint(String path) =>
      Uri.parse('${_baseUrl.replaceAll(RegExp(r'/+$'), '')}/$path');

  /// Resolves a download URL that may be absolute or relative to the base.
  Uri _resolve(String url) {
    final Uri parsed = Uri.parse(url);
    return parsed.hasScheme
        ? parsed
        : _endpoint(url.replaceFirst(RegExp('^/'), ''));
  }

  Future<http.Response> _send(
    http.BaseRequest request,
    Duration timeout,
  ) async {
    final http.StreamedResponse streamed = await _client
        .send(request)
        .timeout(timeout);
    return http.Response.fromStream(streamed);
  }

  void _throwUnlessOk(http.Response response, String stage) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw _httpFailure(
      response.statusCode,
      stage,
      detail: _messageFrom(response.body),
    );
  }

  /// Maps a status code onto the failure the user should see.
  ///
  /// The distinctions that matter to someone holding a phone: their file was
  /// refused, they are out of allowance, or the service is having a bad day and
  /// the right move is to wait. Everything else collapses into one honest
  /// "did not work".
  Failure _httpFailure(int status, String stage, {String? detail}) {
    if (status == 401 || status == 403) {
      return const AuthFailure(
        message:
            'The conversion service refused this request. Sign in again and '
            'retry.',
        code: 'conversion_unauthorised',
      );
    }
    if (status == 402 || status == 429) {
      return const PremiumRequiredFailure(
        message:
            'You have used up the conversions included with your plan. They '
            'reset shortly, or Pro raises the limit.',
        code: 'conversion_quota',
      );
    }
    if (status == 413) {
      return const ValidationFailure(
        message:
            'That document is larger than the conversion service accepts. '
            'Splitting it first will get it through.',
        code: 'conversion_too_large',
      );
    }
    if (status == 415 || status == 422) {
      return ValidationFailure(
        message: detail?.isNotEmpty ?? false
            ? detail!
            : 'The conversion service could not read that file. It may be '
                  'damaged, or not the format its extension claims.',
        code: 'conversion_unsupported_input',
      );
    }
    if (status >= 500) {
      return const NetworkFailure(
        message:
            'The conversion service is having trouble. Please try again in a '
            'few minutes.',
        code: 'conversion_server_error',
      );
    }

    AppLogger.warn('Conversion $stage failed with HTTP $status');
    return NetworkFailure(
      message: detail?.isNotEmpty ?? false
          ? detail!
          : 'The conversion could not be completed.',
      code: 'conversion_http_$status',
    );
  }

  /// The failure for a job the service itself reported as failed.
  Failure _serviceFailure(String? message) => PdfFailure(
    message: _isShowable(message)
        ? message!
        : 'The conversion service could not convert that document.',
    code: 'conversion_failed',
  );

  /// Whether a message from the service is fit to show a user.
  ///
  /// A stack trace, a Java class name or a wall of text is not a message, and
  /// putting one in a snackbar tells the user nothing while looking like a crash.
  static bool _isShowable(String? message) {
    final String text = (message ?? '').trim();
    if (text.isEmpty || text.length > 200) return false;
    if (text.contains('\n')) return false;
    if (RegExp(
      r'(Exception|Error|Traceback|\bat [a-z]+\.[a-z]+\.)',
    ).hasMatch(text)) {
      return false;
    }
    return true;
  }

  Map<String, dynamic> _decodeJson(String body) {
    try {
      final Object? decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      // A service that answers a JSON endpoint with HTML is almost always a
      // captive portal or a proxy error page, and neither is a conversion.
      throw const NetworkFailure(
        message:
            'The conversion service sent something this app could not read. '
            'If you are on a public network, check that you are signed in to '
            'it.',
        code: 'conversion_bad_response',
      );
    }
  }

  String? _messageFrom(String body) {
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final Object? message = decoded['message'] ?? decoded['error'];
        return message is String && _isShowable(message) ? message : null;
      }
    } catch (_) {
      // Not JSON; there is nothing to quote.
    }
    return null;
  }

  /// Reads a job out of a response body.
  ///
  /// Tolerant of the field names a service might reasonably use, because a client
  /// that breaks when `job_id` becomes `id` is a client that breaks on a deploy
  /// it should have survived. [ConversionStage.parse] does the same for statuses.
  ///
  /// Public so the shape can be tested against recorded payloads without a
  /// server. That matters more than usual here: this is the one part of Phase 8
  /// that cannot be exercised end to end until the service exists.
  static ConversionJob jobFromJson(
    Map<String, dynamic> body, {
    String fallbackId = '',
  }) {
    String? stringAt(List<String> keys) {
      for (final String key in keys) {
        final Object? value = body[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    final double? progress = switch (body['progress'] ?? body['percent']) {
      final num n => n > 1 ? n.toDouble() / 100 : n.toDouble(),
      _ => null,
    };

    return ConversionJob(
      id: stringAt(<String>['id', 'job_id', 'jobId']) ?? fallbackId,
      stage: ConversionStage.parse(stringAt(<String>['status', 'state'])),
      progress: progress,
      downloadUrl: stringAt(<String>[
        'download_url',
        'downloadUrl',
        'result_url',
        'resultUrl',
        'url',
      ]),
      message: stringAt(<String>['message', 'error', 'detail']),
    );
  }

  ConversionJob _jobFrom(Map<String, dynamic> body, {String fallbackId = ''}) =>
      jobFromJson(body, fallbackId: fallbackId);
}
