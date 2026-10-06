import 'dart:async';

import '../../../core/constants/storage_keys.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/services/preferences_service.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Local-only authentication, used when Firebase is not configured or its
/// initialisation failed.
///
/// The point is that the product still works: every PDF tool in this app runs
/// on-device, so a user with no account and no network should reach the home
/// screen and start merging files. Anything that genuinely needs an identity —
/// cloud sync, cross-device backup — checks `AppUser.canSync` and offers to
/// sign in at that moment instead of blocking the front door.
class GuestAuthRepository implements AuthRepository {
  GuestAuthRepository(this._prefs) {
    if (_prefs.getBool(_sessionKey)) {
      _current = const AppUser.guest();
    }
    _controller.add(_current);
  }

  static const String _sessionKey = '${StorageKeys.onboardingComplete}.guest';

  final PreferencesService _prefs;
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  AppUser? _current;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Future<Result<AppUser>> signInAnonymously() async {
    _current = const AppUser.guest();
    _controller.add(_current);
    await _prefs.setBool(_sessionKey, value: true);
    return const Result<AppUser>.success(AppUser.guest());
  }

  @override
  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  }) async => _unavailable();

  @override
  Future<Result<AppUser>> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async => _unavailable();

  @override
  Future<Result<AppUser>> signInWithGoogle() async => _unavailable();

  @override
  Future<Result<AppUser>> signInWithApple() async => _unavailable();

  @override
  Future<Result<AppUser>> linkEmailToAnonymous({
    required String email,
    required String password,
  }) async => _unavailable();

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async =>
      _unavailableVoid();

  @override
  Future<Result<void>> sendEmailVerification() async =>
      const Result<void>.success(null);

  @override
  Future<Result<void>> updateDisplayName(String name) async =>
      const Result<void>.success(null);

  @override
  Future<Result<void>> signOut() async {
    _current = null;
    _controller.add(null);
    await _prefs.remove(_sessionKey);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> deleteAccount() => signOut();

  Future<void> dispose() => _controller.close();

  static const AuthFailure _accountsUnavailable = AuthFailure(
    message:
        'Accounts are unavailable in this build. You can keep using every '
        'on-device tool as a guest.',
    code: 'accounts_unavailable',
  );

  Result<AppUser> _unavailable() =>
      const Result<AppUser>.failure(_accountsUnavailable);

  Result<void> _unavailableVoid() =>
      const Result<void>.failure(_accountsUnavailable);
}
