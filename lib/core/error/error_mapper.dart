import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:isar_community/isar.dart';

import 'failure.dart';
import 'result.dart';

/// Translates every exception the app can realistically see into a [Failure].
///
/// This is the only place in the codebase that knows about `FirebaseException`,
/// `IsarError`, `SocketException` and friends. Keeping the knowledge here is
/// what lets the rest of the app depend on the domain layer alone.
abstract final class ErrorMapper {
  static Failure map(Object error, [StackTrace? stackTrace]) {
    // Already mapped — pass through untouched.
    if (error is Failure) return error;

    return switch (error) {
      final FirebaseAuthException e => _mapFirebaseAuth(e, stackTrace),
      final FirebaseException e => _mapFirebase(e, stackTrace),
      final SocketException e => NetworkFailure(
        cause: e,
        stackTrace: stackTrace,
      ),
      final HttpException e => NetworkFailure(cause: e, stackTrace: stackTrace),
      final TimeoutException e => NetworkFailure(
        message: 'That took too long. Please try again.',
        code: 'timeout',
        cause: e,
        stackTrace: stackTrace,
      ),
      final FileSystemException e => _mapFileSystem(e, stackTrace),
      final IsarError e => DatabaseFailure(cause: e, stackTrace: stackTrace),
      final PlatformException e => _mapPlatform(e, stackTrace),
      final MissingPluginException e => UnknownFailure(
        message: 'This feature is not available on your device.',
        code: 'missing_plugin',
        cause: e,
        stackTrace: stackTrace,
      ),
      final FormatException e => ValidationFailure(
        message: 'That value could not be read.',
        cause: e,
        stackTrace: stackTrace,
      ),
      _ => UnknownFailure(cause: error, stackTrace: stackTrace),
    };
  }

  static Failure _mapFirebaseAuth(
    FirebaseAuthException e,
    StackTrace? stackTrace,
  ) {
    final String message = switch (e.code) {
      'invalid-email' => 'That email address is not valid.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists with that email.',
      'weak-password' => 'Choose a stronger password (at least 8 characters).',
      'requires-recent-login' => 'Please sign in again to continue.',
      'account-exists-with-different-credential' =>
        'This email is already linked to a different sign-in method.',
      'operation-not-allowed' => 'That sign-in method is not enabled.',
      'too-many-requests' => 'Too many attempts. Try again in a few minutes.',
      'network-request-failed' =>
        'No internet connection. Check your network and try again.',
      _ => 'We could not sign you in. Please try again.',
    };

    if (e.code == 'network-request-failed') {
      return NetworkFailure(message: message, cause: e, stackTrace: stackTrace);
    }

    return AuthFailure(
      message: message,
      code: 'auth_${e.code}',
      cause: e,
      stackTrace: stackTrace,
    );
  }

  static Failure _mapFirebase(FirebaseException e, StackTrace? stackTrace) {
    return switch (e.code) {
      'unavailable' ||
      'deadline-exceeded' => NetworkFailure(cause: e, stackTrace: stackTrace),
      'permission-denied' || 'unauthorized' => AuthFailure(
        message: 'You do not have access to that.',
        code: 'firebase_permission_denied',
        cause: e,
        stackTrace: stackTrace,
      ),
      'quota-exceeded' => StorageFailure(
        message: 'Cloud storage quota exceeded.',
        code: 'quota_exceeded',
        cause: e,
        stackTrace: stackTrace,
      ),
      _ => UnknownFailure(
        message: 'A cloud service error occurred.',
        code: 'firebase_${e.code}',
        cause: e,
        stackTrace: stackTrace,
      ),
    };
  }

  static Failure _mapFileSystem(FileSystemException e, StackTrace? stackTrace) {
    // errno 13 (EACCES) / 1 (EPERM) on POSIX, 5 (ERROR_ACCESS_DENIED) on Win.
    final int? errno = e.osError?.errorCode;
    if (errno == 13 || errno == 1 || errno == 5) {
      return PermissionFailure(
        message: 'Storage permission is required to open that file.',
        cause: e,
        stackTrace: stackTrace,
      );
    }
    if (errno == 28) {
      return StorageFailure(
        message: 'Not enough space left on this device.',
        code: 'storage_full',
        cause: e,
        stackTrace: stackTrace,
      );
    }
    return StorageFailure(cause: e, stackTrace: stackTrace);
  }

  static Failure _mapPlatform(PlatformException e, StackTrace? stackTrace) {
    final String code = e.code.toLowerCase();
    if (code.contains('permission')) {
      return PermissionFailure(
        message: e.message ?? 'Permission is required to continue.',
        cause: e,
        stackTrace: stackTrace,
      );
    }
    if (code.contains('cancel')) {
      return CancelledFailure(cause: e, stackTrace: stackTrace);
    }
    if (code.contains('network')) {
      return NetworkFailure(cause: e, stackTrace: stackTrace);
    }
    return UnknownFailure(
      message: e.message ?? 'Something went wrong. Please try again.',
      code: 'platform_${e.code}',
      cause: e,
      stackTrace: stackTrace,
    );
  }
}

/// Runs [body], converting any throw into a [FailureResult].
///
/// This is the standard shape of every repository method in the app.
Future<Result<T>> guardAsync<T>(Future<T> Function() body) async {
  try {
    return Result<T>.success(await body());
  } catch (error, stackTrace) {
    return Result<T>.failure(ErrorMapper.map(error, stackTrace));
  }
}

/// Synchronous counterpart of [guardAsync].
Result<T> guard<T>(T Function() body) {
  try {
    return Result<T>.success(body());
  } catch (error, stackTrace) {
    return Result<T>.failure(ErrorMapper.map(error, stackTrace));
  }
}
