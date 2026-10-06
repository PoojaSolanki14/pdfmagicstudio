import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Firebase-backed authentication.
///
/// Google and Apple sign-in are both federated flows that hand back a token
/// which is then exchanged with Firebase. Two details that are easy to get
/// wrong and are handled explicitly here:
///
///  * `google_sign_in` 7.x replaced the old `signIn()` with an `initialize()`
///    plus `authenticate()` pair, and no longer returns an access token — the
///    ID token alone is what Firebase needs;
///  * Apple requires a nonce: the raw value goes to Firebase and its SHA-256
///    goes to Apple, which is what prevents a captured token being replayed.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth, GoogleSignIn? googleSignIn})
    : _auth = auth ?? fb.FirebaseAuth.instance,
      _google = googleSignIn ?? GoogleSignIn.instance;

  final fb.FirebaseAuth _auth;
  final GoogleSignIn _google;

  Future<void>? _googleInitialisation;

  @override
  Stream<AppUser?> authStateChanges() => _auth
      .authStateChanges()
      .map(_toAppUser)
      .handleError((Object error, StackTrace stackTrace) {
        // A broken auth stream must not take the app down with it.
        AppLogger.error(
          'Auth state stream error',
          error: error,
          stackTrace: stackTrace,
        );
      });

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  // ---------------------------------------------------------------------------
  // Email & anonymous
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AppUser>> signInAnonymously() =>
      _authenticate(_auth.signInAnonymously);

  @override
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) => _authenticate(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<Result<AppUser>> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final Result<AppUser> result = await _authenticate(
      () => _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );

    if (result.isFailure) return result;

    if (displayName != null && displayName.trim().isNotEmpty) {
      await updateDisplayName(displayName.trim());
    }
    // Best-effort: a failed verification email should not fail the sign-up.
    await sendEmailVerification();

    return Result<AppUser>.success(currentUser ?? result.valueOrNull!);
  }

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) =>
      guardAsync<void>(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<Result<void>> sendEmailVerification() => guardAsync<void>(() async {
    final fb.User? user = _auth.currentUser;
    if (user == null || user.emailVerified) return;
    await user.sendEmailVerification();
  });

  // ---------------------------------------------------------------------------
  // Google
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AppUser>> signInWithGoogle() async {
    try {
      // `initialize` must run exactly once per process; the cached future makes
      // concurrent taps on the sign-in button safe.
      _googleInitialisation ??= _google.initialize();
      await _googleInitialisation;

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return const Result<AppUser>.failure(
          AuthFailure(
            message: 'Google sign-in is not available on this device.',
            code: 'google_unsupported',
          ),
        );
      }

      final GoogleSignInAccount account = await _google.authenticate();
      final String? idToken = account.authentication.idToken;

      if (idToken == null) {
        return const Result<AppUser>.failure(
          AuthFailure(
            message: 'Google did not return a valid token. Please try again.',
            code: 'google_no_token',
          ),
        );
      }

      return _authenticate(
        () => _auth.signInWithCredential(
          fb.GoogleAuthProvider.credential(idToken: idToken),
        ),
      );
    } on GoogleSignInException catch (error, stackTrace) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return Result<AppUser>.failure(
          CancelledFailure(cause: error, stackTrace: stackTrace),
        );
      }
      AppLogger.warn(
        'Google sign-in failed: ${error.code}',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<AppUser>.failure(
        AuthFailure(
          message: 'Google sign-in did not complete. Please try again.',
          code: 'google_${error.code.name}',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } catch (error, stackTrace) {
      return Result<AppUser>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  // ---------------------------------------------------------------------------
  // Apple
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AppUser>> signInWithApple() async {
    if (!Platform.isIOS && !Platform.isMacOS) {
      return const Result<AppUser>.failure(
        AuthFailure(
          message: 'Apple sign-in is only available on Apple devices.',
          code: 'apple_unsupported',
        ),
      );
    }

    try {
      if (!await SignInWithApple.isAvailable()) {
        return const Result<AppUser>.failure(
          AuthFailure(
            message: 'Apple sign-in is not available on this device.',
            code: 'apple_unavailable',
          ),
        );
      }

      final String rawNonce = _generateNonce();

      final AuthorizationCredentialAppleID credential =
          await SignInWithApple.getAppleIDCredential(
            scopes: <AppleIDAuthorizationScopes>[
              AppleIDAuthorizationScopes.email,
              AppleIDAuthorizationScopes.fullName,
            ],
            nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
          );

      final Result<AppUser> result = await _authenticate(
        () => _auth.signInWithCredential(
          fb.OAuthProvider('apple.com').credential(
            idToken: credential.identityToken,
            rawNonce: rawNonce,
            accessToken: credential.authorizationCode,
          ),
        ),
      );

      // Apple returns the user's name only on the very first authorisation, so
      // it has to be captured now or it is lost for good.
      final String fullName = <String?>[
        credential.givenName,
        credential.familyName,
      ].whereType<String>().join(' ').trim();

      if (result.isSuccess &&
          fullName.isNotEmpty &&
          (_auth.currentUser?.displayName ?? '').isEmpty) {
        await updateDisplayName(fullName);
      }

      return result;
    } on SignInWithAppleAuthorizationException catch (error, stackTrace) {
      if (error.code == AuthorizationErrorCode.canceled) {
        return Result<AppUser>.failure(
          CancelledFailure(cause: error, stackTrace: stackTrace),
        );
      }
      return Result<AppUser>.failure(
        AuthFailure(
          message: 'Apple sign-in did not complete. Please try again.',
          code: 'apple_${error.code.name}',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } catch (error, stackTrace) {
      return Result<AppUser>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  // ---------------------------------------------------------------------------
  // Account management
  // ---------------------------------------------------------------------------

  @override
  Future<Result<AppUser>> linkEmailToAnonymous({
    required String email,
    required String password,
  }) async {
    final fb.User? user = _auth.currentUser;
    if (user == null || !user.isAnonymous) {
      return const Result<AppUser>.failure(
        AuthFailure(
          message: 'There is no guest session to upgrade.',
          code: 'link_not_anonymous',
        ),
      );
    }

    return _authenticate(
      () => user.linkWithCredential(
        fb.EmailAuthProvider.credential(
          email: email.trim(),
          password: password,
        ),
      ),
    );
  }

  @override
  Future<Result<void>> updateDisplayName(String name) =>
      guardAsync<void>(() async {
        final fb.User? user = _auth.currentUser;
        if (user == null) throw const AuthFailure(code: 'not_signed_in');
        await user.updateDisplayName(name.trim());
        await user.reload();
      });

  @override
  Future<Result<void>> signOut() => guardAsync<void>(() async {
    // Sign out of the federated provider too, otherwise the next sign-in
    // silently reuses the same account without showing the picker.
    try {
      await _google.signOut();
    } catch (error) {
      AppLogger.debug('Google sign-out skipped', data: error);
    }
    await _auth.signOut();
  });

  @override
  Future<Result<void>> deleteAccount() => guardAsync<void>(() async {
    final fb.User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure(code: 'not_signed_in');
    try {
      await _google.disconnect();
    } catch (_) {
      // Not a Google session.
    }
    await user.delete();
  });

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<Result<AppUser>> _authenticate(
    Future<fb.UserCredential> Function() action,
  ) async {
    try {
      final fb.UserCredential credential = await action();
      final AppUser? user = _toAppUser(credential.user);
      if (user == null) {
        return const Result<AppUser>.failure(
          AuthFailure(code: 'no_user_returned'),
        );
      }
      return Result<AppUser>.success(user);
    } catch (error, stackTrace) {
      return Result<AppUser>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  AppUser? _toAppUser(fb.User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      method: _methodOf(user),
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      isEmailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime,
      lastSignInAt: user.metadata.lastSignInTime,
    );
  }

  AuthMethod _methodOf(fb.User user) {
    if (user.isAnonymous) return AuthMethod.anonymous;
    final Set<String> providers = user.providerData
        .map((fb.UserInfo info) => info.providerId)
        .toSet();
    if (providers.contains('google.com')) return AuthMethod.google;
    if (providers.contains('apple.com')) return AuthMethod.apple;
    return AuthMethod.email;
  }

  /// Cryptographically random string for the Apple sign-in replay guard.
  static String _generateNonce([int length = 32]) {
    const String charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final Random random = Random.secure();
    return List<String>.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }
}
