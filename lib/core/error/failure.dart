import 'package:equatable/equatable.dart';

/// A domain-level description of something that went wrong.
///
/// Repositories never leak raw [Exception]s to controllers. They catch, map via
/// `ErrorMapper`, and return a [Failure] — so the presentation layer always has
/// a message it can show and a stable [code] it can branch on.
sealed class Failure extends Equatable implements Exception {
  const Failure({
    required this.message,
    required this.code,
    this.cause,
    this.stackTrace,
  });

  /// Human-readable, already localised-enough to put in a snackbar.
  final String message;

  /// Stable machine identifier, used for analytics and for branching.
  final String code;

  /// The original error, kept for Crashlytics — never shown to the user.
  final Object? cause;

  final StackTrace? stackTrace;

  /// Whether retrying the same operation could plausibly succeed.
  bool get isRetryable => switch (this) {
    NetworkFailure() => true,
    StorageFailure() => true,
    UnknownFailure() => true,
    _ => false,
  };

  @override
  List<Object?> get props => <Object?>[message, code];

  @override
  String toString() => '$runtimeType($code): $message';
}

/// No connectivity, timeout, DNS, or a 5xx from a backend.
final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'No internet connection. Check your network and try again.',
    super.code = 'network',
    super.cause,
    super.stackTrace,
  });
}

/// Reading, writing, or deleting on disk failed.
final class StorageFailure extends Failure {
  const StorageFailure({
    super.message = 'Could not access that file. It may have been moved.',
    super.code = 'storage',
    super.cause,
    super.stackTrace,
  });
}

/// The device denied a runtime permission we need.
final class PermissionFailure extends Failure {
  const PermissionFailure({
    super.message = 'Permission is required to continue.',
    super.code = 'permission',
    this.isPermanentlyDenied = false,
    super.cause,
    super.stackTrace,
  });

  /// When true the OS will not prompt again — the user must go to Settings.
  final bool isPermanentlyDenied;

  @override
  List<Object?> get props => <Object?>[message, code, isPermanentlyDenied];
}

/// Sign-in, sign-up, token refresh, or account-linking failed.
final class AuthFailure extends Failure {
  const AuthFailure({
    super.message = 'We could not sign you in. Please try again.',
    super.code = 'auth',
    super.cause,
    super.stackTrace,
  });
}

/// The local Isar database could not be opened or a write failed.
final class DatabaseFailure extends Failure {
  const DatabaseFailure({
    super.message = 'Local data could not be saved.',
    super.code = 'database',
    super.cause,
    super.stackTrace,
  });
}

/// A PDF could not be parsed, was corrupt, or a processing step failed.
final class PdfFailure extends Failure {
  const PdfFailure({
    super.message = 'This PDF could not be processed.',
    super.code = 'pdf',
    super.cause,
    super.stackTrace,
  });
}

/// The PDF is encrypted and we do not have (or were given a wrong) password.
final class PdfPasswordFailure extends Failure {
  const PdfPasswordFailure({
    super.message = 'This PDF is password protected.',
    super.code = 'pdf_password',
    super.cause,
    super.stackTrace,
  });
}

/// The user asked for something the free tier does not include.
final class PremiumRequiredFailure extends Failure {
  const PremiumRequiredFailure({
    super.message = 'This feature is part of PDF Magic Studio Pro.',
    super.code = 'premium_required',
    super.cause,
    super.stackTrace,
  });
}

/// Input the user supplied is not usable (empty selection, bad page range…).
final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'validation',
    super.cause,
    super.stackTrace,
  });
}

/// The user backed out of a long-running operation.
final class CancelledFailure extends Failure {
  const CancelledFailure({
    super.message = 'Operation cancelled.',
    super.code = 'cancelled',
    super.cause,
    super.stackTrace,
  });
}

/// Anything we did not anticipate. Always reported to Crashlytics.
final class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = 'Something went wrong. Please try again.',
    super.code = 'unknown',
    super.cause,
    super.stackTrace,
  });
}
