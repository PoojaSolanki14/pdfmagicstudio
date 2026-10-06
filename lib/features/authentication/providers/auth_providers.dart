import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/analytics_service.dart';
import '../data/firebase_auth_repository.dart';
import '../data/guest_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Selects the auth backend for this build.
///
/// The whole app depends on `AuthRepository`, never on either implementation,
/// so swapping to guest mode when Firebase is unavailable changes nothing above
/// this line.
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) {
      if (ref.watch(firebaseAvailableProvider)) {
        return FirebaseAuthRepository();
      }
      final GuestAuthRepository repository = GuestAuthRepository(
        ref.watch(preferencesServiceProvider),
      );
      ref.onDispose(repository.dispose);
      return repository;
    }, name: 'authRepository');

/// The live session. Null means signed out.
final StreamProvider<AppUser?> authStateProvider = StreamProvider<AppUser?>(
  (Ref ref) => ref.watch(authRepositoryProvider).authStateChanges(),
  name: 'authState',
);

/// The current user without the async wrapper, for widgets that render after
/// the router has already established there is a session.
final Provider<AppUser?> currentUserProvider = Provider<AppUser?>(
  (Ref ref) => ref.watch(authStateProvider).value,
  name: 'currentUser',
);

final Provider<bool> isSignedInProvider = Provider<bool>(
  (Ref ref) => ref.watch(currentUserProvider) != null,
  name: 'isSignedIn',
);

/// What the sign-in screen is doing right now.
enum AuthAction { none, anonymous, email, register, google, apple, reset }

/// Transient state of the sign-in form: which button is spinning, and the last
/// error to show.
class AuthUiState {
  const AuthUiState({this.pending = AuthAction.none, this.failure});

  final AuthAction pending;
  final Failure? failure;

  bool get isBusy => pending != AuthAction.none;

  bool isPending(AuthAction action) => pending == action;
}

/// Drives sign-in, registration and sign-out.
///
/// Success is not pushed into this state — the router reacts to
/// [authStateProvider] instead, so there is exactly one place that decides
/// where a signed-in user lands.
class AuthController extends Notifier<AuthUiState> {
  @override
  AuthUiState build() => const AuthUiState();

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  AnalyticsService get _analytics => ref.read(analyticsServiceProvider);

  Future<bool> continueAsGuest() =>
      _run(AuthAction.anonymous, 'anonymous', _repository.signInAnonymously);

  Future<bool> signInWithGoogle() =>
      _run(AuthAction.google, 'google', _repository.signInWithGoogle);

  Future<bool> signInWithApple() =>
      _run(AuthAction.apple, 'apple', _repository.signInWithApple);

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) => _run(
    AuthAction.email,
    'password',
    () => _repository.signInWithEmail(email: email, password: password),
  );

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) => _run(
    AuthAction.register,
    'password_signup',
    () => _repository.registerWithEmail(
      email: email,
      password: password,
      displayName: displayName,
    ),
  );

  Future<bool> sendPasswordReset(String email) async {
    state = const AuthUiState(pending: AuthAction.reset);
    final Result<void> result = await _repository.sendPasswordResetEmail(email);
    return result.fold(
      onSuccess: (_) {
        state = const AuthUiState();
        return true;
      },
      onFailure: (Failure failure) {
        state = AuthUiState(failure: failure);
        return false;
      },
    );
  }

  Future<void> signOut() async {
    final Result<void> result = await _repository.signOut();
    final Failure? failure = result.failureOrNull;
    if (failure != null) {
      state = AuthUiState(failure: failure);
    }
  }

  /// Clears the error banner, e.g. when the user edits the form again.
  void clearFailure() {
    if (state.failure != null) state = AuthUiState(pending: state.pending);
  }

  Future<bool> _run(
    AuthAction action,
    String analyticsMethod,
    Future<Result<AppUser>> Function() body,
  ) async {
    state = AuthUiState(pending: action);
    final Result<AppUser> result = await body();

    return result.fold(
      onSuccess: (AppUser user) {
        state = const AuthUiState();
        unawaited(_analytics.logSignIn(analyticsMethod));
        unawaited(_analytics.setUserId(user.isGuest ? null : user.id));
        unawaited(
          ref
              .read(crashReportingServiceProvider)
              .setUserId(user.isGuest ? null : user.id),
        );
        return true;
      },
      onFailure: (Failure failure) {
        // A cancelled federated flow is a normal outcome, not an error to show.
        state = AuthUiState(
          failure: failure is CancelledFailure ? null : failure,
        );
        return false;
      },
    );
  }
}

final NotifierProvider<AuthController, AuthUiState> authControllerProvider =
    NotifierProvider<AuthController, AuthUiState>(
      AuthController.new,
      name: 'authController',
    );
