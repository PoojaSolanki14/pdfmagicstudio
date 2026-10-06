import 'dart:async';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../database/entities/cloud_cache_entity.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../domain/cloud_entry.dart';
import '../domain/cloud_storage_repository.dart';
import 'cloud_cache_store.dart';
import 'google_drive_client.dart';

/// Google Drive, as the rest of the app sees it.
///
/// Three responsibilities, and the split matters: [GoogleDriveClient] speaks
/// HTTP and knows nothing about accounts or caching, [CloudCacheStore] persists
/// and knows nothing about Drive, and this class holds the session and joins the
/// two. That is what makes adding a second provider a new file rather than an
/// edit to the browser.
///
/// **Authentication and authorisation are separate, deliberately.** Signing in
/// with Google establishes *who* the user is and is what `FirebaseAuthRepository`
/// does. Reading their Drive needs a *grant* for the Drive scope, which is a
/// second consent prompt, and the two are kept apart because the app must work
/// for someone who signs in with Google and never wants it near their Drive.
/// `google_sign_in` 7.x models this exactly: `authenticate()` for the first,
/// `authorizationClient` for the second.
///
/// **Read-only.** The scope requested cannot write, rename, move or delete. A
/// bug in this file cannot damage a user's Drive; the worst it can do is fail to
/// import a file.
class GoogleDriveRepository implements CloudStorageRepository {
  // Named parameters cannot begin with an underscore, so the initializing
  // formal this lint asks for is not expressible here.
  // ignore_for_file: prefer_initializing_formals
  GoogleDriveRepository({
    required CloudCacheStore cache,
    GoogleSignIn? googleSignIn,
    GoogleDriveClient? client,
  }) : _cache = cache,
       _google = googleSignIn ?? GoogleSignIn.instance {
    _client = client ?? GoogleDriveClient(authorize: _authorize);
  }

  final CloudCacheStore _cache;
  final GoogleSignIn _google;
  late final GoogleDriveClient _client;

  /// `initialize` must run exactly once per process. The cached future makes
  /// concurrent calls — a restore racing a tap on Connect — safe.
  Future<void>? _initialisation;

  CloudAccount? _account;

  /// The account the current Drive grant belongs to.
  ///
  /// Held so `authorizationClient` can be scoped to a specific user rather than
  /// to "whoever the platform thinks is current": on a device with two Google
  /// accounts, the unscoped client can hand back a token for the wrong one, and
  /// the resulting listing is somebody else's files.
  GoogleSignInAccount? _signedIn;

  @override
  CloudProvider get provider => CloudProvider.googleDrive;

  @override
  bool get isConfigured => AppConfig.isGoogleDriveConfigured;

  @override
  CloudAccount? get account => _account;

  void close() => _client.close();

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  @override
  Future<Result<CloudAccount>> connect() async {
    if (!isConfigured) return const Result<CloudAccount>.failure(_unconfigured);

    try {
      await _initialise();

      if (!_google.supportsAuthenticate()) {
        return const Result<CloudAccount>.failure(
          AuthFailure(
            message: 'Google sign-in is not available on this device.',
            code: 'drive_unsupported',
          ),
        );
      }

      // `scopeHint` lets a platform that supports it collapse the sign-in and
      // the consent prompt into one. Where it does not, the explicit
      // `authorizeScopes` below is what actually obtains the grant — which is
      // why the hint is a hint and not a request.
      final GoogleSignInAccount signedIn = await _google.authenticate(
        scopeHint: GoogleDriveClient.scopes,
      );

      // Throws rather than returning null when the user declines, which is what
      // distinguishes "said no" from "already had it".
      await signedIn.authorizationClient.authorizeScopes(
        GoogleDriveClient.scopes,
      );

      _signedIn = signedIn;
      return Result<CloudAccount>.success(_adopt(signedIn));
    } on GoogleSignInException catch (error, stackTrace) {
      return Result<CloudAccount>.failure(_mapSignIn(error, stackTrace));
    } catch (error, stackTrace) {
      return Result<CloudAccount>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  @override
  Future<Result<CloudAccount?>> restoreSession() async {
    if (!isConfigured) return const Result<CloudAccount?>.success(null);

    try {
      await _initialise();

      // Null is the ordinary first-run answer, not a failure: there is simply
      // no session to pick up, and the browser should open on the connect
      // prompt rather than on an error.
      final GoogleSignInAccount? signedIn = await _google
          .attemptLightweightAuthentication();
      if (signedIn == null) return const Result<CloudAccount?>.success(null);

      // Signed in is not authorised. Someone who signed in with Google and
      // never granted Drive access must land on the consent prompt, not on an
      // empty folder that looks like a Drive with nothing in it.
      final GoogleSignInClientAuthorization? grant = await signedIn
          .authorizationClient
          .authorizationForScopes(GoogleDriveClient.scopes);
      if (grant == null) return const Result<CloudAccount?>.success(null);

      _signedIn = signedIn;
      return Result<CloudAccount?>.success(_adopt(signedIn));
    } on GoogleSignInException catch (error, stackTrace) {
      // A silent restore that fails is not something to show anyone: it means
      // "start from the connect button", which is where the user already is.
      AppLogger.debug(
        'Drive session could not be restored: ${error.code}',
        data: stackTrace,
      );
      return const Result<CloudAccount?>.success(null);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Drive session restore failed',
        error: error,
        stackTrace: stackTrace,
      );
      return const Result<CloudAccount?>.success(null);
    }
  }

  @override
  Future<Result<void>> disconnect() => guardAsync<void>(() async {
    final GoogleSignInAccount? signedIn = _signedIn;
    _signedIn = null;
    _account = null;

    // The cached rows describe one account's Drive. Keeping them past a
    // disconnect would show the next user of this device somebody else's file
    // names, which is a privacy problem rather than a stale-data one.
    await _cache.clear(provider);

    if (signedIn == null) return;

    try {
      // Revokes the Drive grant specifically. Signing out would end the Google
      // *session* as well, which is more than was asked: disconnecting Drive
      // must not sign the user out of the app.
      final GoogleSignInClientAuthorization? grant = await signedIn
          .authorizationClient
          .authorizationForScopes(GoogleDriveClient.scopes);
      if (grant != null) {
        await signedIn.authorizationClient.clearAuthorizationToken(
          accessToken: grant.accessToken,
        );
      }
    } catch (error) {
      // The token may already be gone. The local session is what matters and
      // it is cleared above.
      AppLogger.debug('Drive token clear skipped', data: error);
    }
  });

  // ---------------------------------------------------------------------------
  // Browsing
  // ---------------------------------------------------------------------------

  @override
  Future<Result<CloudListing>> list({String? folderId, String? pageToken}) =>
      guardAsync<CloudListing>(
        () => _client.listFolder(folderId: folderId, pageToken: pageToken),
      );

  @override
  Future<Result<CloudListing>> search(String query, {String? pageToken}) =>
      guardAsync<CloudListing>(
        () => _client.search(query, pageToken: pageToken),
      );

  @override
  Future<Result<File>> download(
    CloudEntry entry,
    File target, {
    JobProgressCallback? onProgress,
  }) => guardAsync<File>(
    () => _client.downloadTo(entry, target, onProgress: onProgress),
  );

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<void> _initialise() {
    return _initialisation ??= _google.initialize();
  }

  /// Supplies the `Authorization` header the client asks for.
  ///
  /// Scoped to [_signedIn] when there is one. `interactive: false` is the silent
  /// path and returns null when no valid grant is in hand; the client turns that
  /// into an [AuthFailure] the browser renders as "connect again", which is the
  /// only honest thing to do — re-prompting for consent from inside a listing
  /// the user did not initiate would be a modal appearing out of nowhere.
  Future<Map<String, String>?> _authorize({required bool interactive}) {
    final GoogleSignInAuthorizationClient client =
        _signedIn?.authorizationClient ?? _google.authorizationClient;

    return client.authorizationHeaders(
      GoogleDriveClient.scopes,
      promptIfNecessary: interactive,
    );
  }

  CloudAccount _adopt(GoogleSignInAccount signedIn) {
    final CloudAccount adopted = CloudAccount(
      provider: provider,
      id: signedIn.id,
      displayName: signedIn.displayName,
      email: signedIn.email,
      photoUrl: signedIn.photoUrl,
    );
    _account = adopted;
    return adopted;
  }

  static Failure _mapSignIn(
    GoogleSignInException error,
    StackTrace stackTrace,
  ) {
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return CancelledFailure(cause: error, stackTrace: stackTrace);
    }

    AppLogger.warn(
      'Drive connect failed: ${error.code}',
      error: error,
      stackTrace: stackTrace,
    );

    return AuthFailure(
      message: switch (error.code) {
        GoogleSignInExceptionCode.uiUnavailable =>
          'Google could not show the sign-in screen. Close the app fully and '
              'try again.',
        GoogleSignInExceptionCode.clientConfigurationError =>
          'This build is not registered with Google for Drive access. Nothing '
              'is wrong with your account.',
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google Play services could not complete the sign-in. Updating it '
              'from the Play Store usually resolves this.',
        _ => 'Connecting to Drive did not complete. Please try again.',
      },
      code: 'drive_${error.code.name}',
      cause: error,
      stackTrace: stackTrace,
    );
  }

  static const AuthFailure _unconfigured = AuthFailure(
    message:
        'This build has no Google credentials, so it cannot reach Drive. '
        'Nothing is broken — the capability is not part of this copy of the '
        'app.',
    code: 'drive_unconfigured',
  );
}
