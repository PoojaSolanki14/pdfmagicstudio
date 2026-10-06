import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/error/failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/isolate_runner.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../domain/cloud_entry.dart';

/// Supplies an `Authorization` header for the Drive scope.
///
/// `interactive: false` must never show UI — it is used on the silent path when
/// the browser reopens. Returning null means "no grant available", which the
/// caller turns into a prompt rather than a failure.
typedef DriveAuthorization =
    Future<Map<String, String>?> Function({required bool interactive});

/// Google Drive v3, over REST.
///
/// **Why REST and not `googleapis`.** That package brings a generated client for
/// every Google API and a second auth stack (`googleapis_auth`) alongside the
/// `google_sign_in` this app already ships for Firebase. What is needed here is
/// three endpoints — list, get, export — and the token already in hand. A
/// megabyte of generated code and a duplicate OAuth implementation is a poor
/// trade for that, and the same reasoning kept dio out in Phase 8.
///
/// **What it can see.** My Drive, read-only, excluding the trash. Shared drives
/// are not listed: they need `corpora=drive` plus a drive id per request, which
/// is a second browse mode with its own picker, and shipping half of it would be
/// worse than saying it is not there.
///
/// **What it never does.** It does not write, rename, move or delete. The scope
/// requested is read-only, so a bug in this file cannot damage a user's Drive.
class GoogleDriveClient {
  // Named parameters cannot begin with an underscore, so the initializing
  // formal this lint asks for is not expressible here.
  // ignore_for_file: prefer_initializing_formals
  GoogleDriveClient({
    required DriveAuthorization authorize,
    http.Client? client,
  }) : _authorize = authorize,
       _client = client ?? http.Client();

  final DriveAuthorization _authorize;
  final http.Client _client;

  static const String filesEndpoint =
      'https://www.googleapis.com/drive/v3/files';

  /// Read-only access to the user's Drive.
  ///
  /// This is one of Google's *restricted* scopes: shipping it on a public
  /// listing requires app verification and, above a certain install count, an
  /// annual third-party security assessment. `drive.file` would avoid all of
  /// that and is useless here — it only ever sees files this app itself created,
  /// which for an import browser is an empty folder.
  static const String scope = 'https://www.googleapis.com/auth/drive.readonly';

  static const List<String> scopes = <String>[scope];

  /// Fields asked for on every list. Naming them rather than taking Drive's
  /// default cuts the response by roughly an order of magnitude, and a listing
  /// of a thousand-file folder over a mobile connection is where that shows.
  static const String _listFields =
      'nextPageToken,files(id,name,mimeType,size,modifiedTime,parents,'
      'headRevisionId)';

  static const int _pageSize = 100;

  static const Duration requestTimeout = Duration(seconds: 30);

  /// Generous: this window holds a whole file coming down a mobile connection.
  static const Duration downloadTimeout = Duration(minutes: 10);

  /// Drive refuses to export a native document larger than this, and says so
  /// with a 403 whose message is not worth showing. Checked up front instead.
  static const int maxExportBytes = 10 * 1024 * 1024;

  void close() => _client.close();

  // -------------------------------------------------------------------------
  // Listing
  // -------------------------------------------------------------------------

  /// One page of a folder's contents, or of My Drive's root when [folderId] is
  /// null.
  Future<CloudListing> listFolder({String? folderId, String? pageToken}) {
    final String parent = (folderId ?? 'root').trim();
    return _list(
      query: '${_quoted(parent)} in parents and trashed = false',
      folderId: folderId,
      pageToken: pageToken,
    );
  }

  /// Name search across the whole account.
  ///
  /// Drive's `contains` is a prefix match on word boundaries rather than a
  /// substring match — searching "port" does not find "report". That is the
  /// server's behaviour and cannot be improved from here; the search field says
  /// so rather than leaving the user to conclude their file is missing.
  Future<CloudListing> search(String query, {String? pageToken}) {
    final String term = query.trim();
    if (term.isEmpty) return Future<CloudListing>.value(CloudListing.empty);

    return _list(
      query: 'name contains ${_quoted(term)} and trashed = false',
      pageToken: pageToken,
    );
  }

  Future<CloudListing> _list({
    required String query,
    String? folderId,
    String? pageToken,
  }) async {
    final Uri uri = Uri.parse(filesEndpoint).replace(
      queryParameters: <String, String>{
        'q': query,
        'fields': _listFields,
        'pageSize': '$_pageSize',
        'orderBy': 'folder,name',
        'spaces': 'drive',
        if ((pageToken ?? '').isNotEmpty) 'pageToken': pageToken!,
      },
    );

    final http.Response response = await _get(uri, timeout: requestTimeout);
    _throwUnlessOk(response, 'list');

    return listingFrom(_decodeJson(response.body), folderId: folderId);
  }

  // -------------------------------------------------------------------------
  // Download
  // -------------------------------------------------------------------------

  /// Writes [entry]'s bytes to [target].
  ///
  /// A native Google document has no bytes, so it is exported as PDF instead —
  /// which is the only way to get a Doc into this app at all, and produces
  /// exactly what printing it would.
  Future<File> downloadTo(
    CloudEntry entry,
    File target, {
    JobProgressCallback? onProgress,
  }) async {
    if (entry.isFolder) {
      throw const ValidationFailure(
        message: 'A folder cannot be imported. Open it and choose a file.',
        code: 'drive_folder_download',
      );
    }

    if (entry.exportsAsPdf && entry.sizeBytes > maxExportBytes) {
      throw const ValidationFailure(
        message:
            'Google will not export a document this large as a PDF. Open it in '
            'Drive and download it as a PDF from there, then import that file.',
        code: 'drive_export_too_large',
      );
    }

    final Uri uri = entry.exportsAsPdf
        ? Uri.parse('$filesEndpoint/${entry.remoteId}/export').replace(
            queryParameters: <String, String>{'mimeType': 'application/pdf'},
          )
        : Uri.parse(
            '$filesEndpoint/${entry.remoteId}',
          ).replace(queryParameters: <String, String>{'alt': 'media'});

    IOSink? sink;
    try {
      final http.Request request = http.Request('GET', uri)
        ..headers.addAll(await _headers(interactive: false));

      final http.StreamedResponse response = await _client
          .send(request)
          .timeout(downloadTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final String body = await response.stream.bytesToString().timeout(
          requestTimeout,
          onTimeout: () => '',
        );
        throw _httpFailure(
          response.statusCode,
          'download',
          detail: _messageFrom(body),
        );
      }

      // Drive omits Content-Length on an export — the PDF is rendered as it is
      // streamed, so its size is not known when the headers go out. The bar is
      // left indeterminate rather than fed an invented total.
      final int expected = response.contentLength ?? entry.sizeBytes;
      int received = 0;

      target.parent.createSync(recursive: true);
      sink = target.openWrite();

      await for (final List<int> chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(
          JobProgress(
            fraction: expected > 0 ? (received / expected).clamp(0.0, 1.0) : -1,
            label: 'Downloading ${entry.name}',
          ),
        );
      }

      await sink.flush();
      await sink.close();
      sink = null;
    } catch (error, stackTrace) {
      await sink?.close();
      _deleteQuietly(target);
      if (error is Failure) rethrow;
      AppLogger.warn(
        'Drive download failed for ${entry.remoteId}',
        error: error,
        stackTrace: stackTrace,
      );
      throw NetworkFailure(
        message:
            'That file could not be downloaded from Drive. Check your '
            'connection and try again.',
        code: 'drive_download',
        cause: error,
        stackTrace: stackTrace,
      );
    }

    if (!target.existsSync() || target.lengthSync() == 0) {
      _deleteQuietly(target);
      throw const NetworkFailure(
        message: 'Drive returned an empty file.',
        code: 'drive_empty_download',
      );
    }

    return target;
  }

  // -------------------------------------------------------------------------
  // Parsing
  // -------------------------------------------------------------------------

  /// Reads a `files.list` response into a listing.
  ///
  /// Public and static so it can be tested against recorded payloads without a
  /// network or a signed-in account — the same seam
  /// `ConversionApiClient.jobFromJson` provides, and it matters for the same
  /// reason: this is the part most likely to break on a response that differs
  /// slightly from what was expected.
  ///
  /// Tolerant by construction. A file with no id is dropped rather than turned
  /// into a row that cannot be opened; an unparseable date becomes null rather
  /// than throwing and losing the other ninety-nine rows in the page.
  static CloudListing listingFrom(
    Map<String, dynamic> body, {
    String? folderId,
  }) {
    final Object? rawFiles = body['files'];
    final List<CloudEntry> entries = <CloudEntry>[
      if (rawFiles is List<dynamic>)
        for (final Object? raw in rawFiles)
          if (raw is Map<String, dynamic>)
            if (entryFrom(raw) case final CloudEntry entry) entry,
    ];

    final Object? token = body['nextPageToken'];

    return CloudListing(
      entries: CloudListing.sorted(entries),
      folderId: folderId,
      nextPageToken: token is String && token.isNotEmpty ? token : null,
    );
  }

  /// One `files` element, or null when it is unusable.
  static CloudEntry? entryFrom(Map<String, dynamic> json) {
    final Object? id = json['id'];
    if (id is! String || id.isEmpty) return null;

    final String? mimeType = json['mimeType'] as String?;
    final bool isFolder = mimeType == 'application/vnd.google-apps.folder';

    final Object? parents = json['parents'];
    final String? parent = parents is List<dynamic> && parents.isNotEmpty
        ? parents.first as String?
        : null;

    final Object? name = json['name'];

    return CloudEntry(
      provider: CloudProvider.googleDrive,
      remoteId: id,
      // Drive always sends a name; an unnamed row would otherwise render as a
      // blank tap target.
      name: name is String && name.trim().isNotEmpty ? name.trim() : 'Untitled',
      isFolder: isFolder,
      parentRemoteId: parent,
      // `size` is a *string* in the v3 JSON — a 64-bit count that would lose
      // precision as a JSON number. Absent for folders and native documents.
      sizeBytes: _intFrom(json['size']),
      mimeType: mimeType,
      revision: json['headRevisionId'] as String?,
      remoteModifiedAt: _dateFrom(json['modifiedTime']),
      exportsAsPdf: CloudEntry.exportableGoogleMimeTypes.contains(mimeType),
    );
  }

  static int _intFrom(Object? value) => switch (value) {
    final int n => n,
    final num n => n.toInt(),
    final String s => int.tryParse(s) ?? 0,
    _ => 0,
  };

  static DateTime? _dateFrom(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;

  // -------------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------------

  Future<Map<String, String>> _headers({required bool interactive}) async {
    final Map<String, String>? authorization = await _authorize(
      interactive: interactive,
    );

    if (authorization == null || authorization.isEmpty) {
      throw const AuthFailure(
        message:
            'This app is no longer authorised to read your Drive. Connect '
            'again to continue.',
        code: 'drive_unauthorised',
      );
    }

    return <String, String>{...authorization, 'Accept': 'application/json'};
  }

  Future<http.Response> _get(Uri uri, {required Duration timeout}) async {
    try {
      return await _client
          .get(uri, headers: await _headers(interactive: false))
          .timeout(timeout);
    } on Failure {
      rethrow;
    } on TimeoutException catch (error, stackTrace) {
      throw NetworkFailure(
        message: 'Drive took too long to answer. Please try again.',
        code: 'drive_timeout',
        cause: error,
        stackTrace: stackTrace,
      );
    } on SocketException catch (error, stackTrace) {
      throw NetworkFailure(cause: error, stackTrace: stackTrace);
    }
  }

  void _throwUnlessOk(http.Response response, String stage) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw _httpFailure(
      response.statusCode,
      stage,
      detail: _messageFrom(response.body),
    );
  }

  /// Maps a Drive status onto the failure the user should see.
  ///
  /// The distinctions that matter to someone holding a phone: the grant has
  /// lapsed and they need to reconnect, they are being rate limited and should
  /// wait, or the file is gone. Everything else collapses into one honest "that
  /// did not work".
  Failure _httpFailure(int status, String stage, {String? detail}) {
    if (status == 401) {
      return const AuthFailure(
        message:
            'Drive access has expired. Connect again to keep browsing your '
            'files.',
        code: 'drive_token_expired',
      );
    }
    if (status == 403) {
      // 403 covers both "you are going too fast" and "you may not read this",
      // and only the message distinguishes them.
      final String reason = (detail ?? '').toLowerCase();
      if (reason.contains('rate') || reason.contains('quota')) {
        return const NetworkFailure(
          message:
              'Drive is rate limiting this app. Wait a moment and try again.',
          code: 'drive_rate_limited',
        );
      }
      return const AuthFailure(
        message:
            'Drive would not allow that. The file may belong to an account or '
            'a shared drive this app has not been given access to.',
        code: 'drive_forbidden',
      );
    }
    if (status == 404) {
      return const ValidationFailure(
        message:
            'That file is no longer in your Drive. It may have been moved or '
            'deleted since this folder was last listed.',
        code: 'drive_not_found',
      );
    }
    if (status == 429) {
      return const NetworkFailure(
        message: 'Drive is rate limiting this app. Try again in a moment.',
        code: 'drive_rate_limited',
      );
    }
    if (status >= 500) {
      return const NetworkFailure(
        message: 'Drive is having trouble. Please try again in a few minutes.',
        code: 'drive_server_error',
      );
    }

    AppLogger.warn('Drive $stage failed with HTTP $status');
    return NetworkFailure(
      message: detail?.isNotEmpty ?? false
          ? detail!
          : 'Drive could not complete that request.',
      code: 'drive_http_$status',
    );
  }

  Map<String, dynamic> _decodeJson(String body) {
    try {
      final Object? decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      throw const NetworkFailure(
        message:
            'Drive sent something this app could not read. If you are on a '
            'public network, check that you are signed in to it.',
        code: 'drive_bad_response',
      );
    }
  }

  /// Pulls Google's own `error.message` out of a response, when there is one
  /// short enough to be worth quoting.
  static String? _messageFrom(String body) {
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final Object? error = decoded['error'];
        final Object? message = error is Map<String, dynamic>
            ? error['message']
            : error;
        if (message is String &&
            message.trim().isNotEmpty &&
            message.length <= 200) {
          return message.trim();
        }
      }
    } catch (_) {
      // Not JSON; there is nothing to quote.
    }
    return null;
  }

  /// Wraps a value for Drive's query language, escaping the quote and the
  /// backslash it uses to escape it. A file named `it's "here"` would otherwise
  /// produce a query Drive rejects — or, worse, one it misparses.
  static String _quoted(String value) {
    final String escaped = value.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
    return "'$escaped'";
  }

  static void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // A leftover scratch file is a smaller problem than masking the failure
      // that put it there.
    }
  }
}
