import '../../../core/error/result.dart';
import 'app_user.dart';

/// Contract every authentication backend must satisfy.
///
/// Two implementations exist: `FirebaseAuthRepository` for real accounts, and
/// `GuestAuthRepository` for when Firebase is unconfigured or unavailable. The
/// controller above them is written against this interface only, so the app
/// behaves identically either way — the difference is whether the session can
/// sync.
abstract interface class AuthRepository {
  /// Emits on every session change, starting with the current one.
  ///
  /// Never emits an error: an auth backend that fails should surface a signed-
  /// out state, not break every widget listening for the user.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<Result<AppUser>> signInAnonymously();

  Future<Result<AppUser>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Result<AppUser>> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  Future<Result<AppUser>> signInWithGoogle();

  Future<Result<AppUser>> signInWithApple();

  Future<Result<void>> sendPasswordResetEmail(String email);

  Future<Result<void>> sendEmailVerification();

  /// Promotes an anonymous session to a permanent account, preserving the uid
  /// so cloud data created while anonymous is not orphaned.
  Future<Result<AppUser>> linkEmailToAnonymous({
    required String email,
    required String password,
  });

  Future<Result<void>> updateDisplayName(String name);

  Future<Result<void>> signOut();

  /// Irreversibly removes the account and its cloud data.
  Future<Result<void>> deleteAccount();
}
