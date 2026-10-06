import 'package:local_auth/local_auth.dart';

import '../constants/app_constants.dart';
import '../error/failure.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';

/// How the device can verify the person holding it.
enum BiometricKind { face, fingerprint, iris, deviceCredential, none }

/// Device-local authentication for the app lock.
///
/// This gates access to the app's own UI only. It is not a substitute for
/// encryption: a PDF protected here is protected by the OS keystore guarding
/// the app-lock secret, whereas a PDF protected by the Phase 6 "Protect" tool
/// is encrypted in the file itself.
class BiometricService {
  BiometricService([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// True when the hardware exists *and* the user has enrolled something.
  Future<bool> get isAvailable async {
    try {
      return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Biometric availability check failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// The strongest enrolled method, used to label the unlock button correctly
  /// ("Unlock with Face ID" vs "Unlock with fingerprint").
  Future<BiometricKind> get primaryKind async {
    try {
      final List<BiometricType> types = await _auth.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return BiometricKind.face;
      if (types.contains(BiometricType.fingerprint)) {
        return BiometricKind.fingerprint;
      }
      if (types.contains(BiometricType.iris)) return BiometricKind.iris;
      if (await _auth.isDeviceSupported()) {
        return BiometricKind.deviceCredential;
      }
      return BiometricKind.none;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Could not read enrolled biometrics',
        error: error,
        stackTrace: stackTrace,
      );
      return BiometricKind.none;
    }
  }

  /// Prompts the user. Returns `Success(true)` only on a positive match.
  ///
  /// [biometricOnly] is false by default so a user without enrolled biometrics
  /// can still unlock with their device PIN — locking them out of their own
  /// documents because they removed a fingerprint would be a defect, not a
  /// security win.
  ///
  /// `persistAcrossBackgrounding` is on so switching to another app to fetch a
  /// password does not cancel the prompt.
  Future<Result<bool>> authenticate({
    String reason = 'Unlock ${AppConstants.appName}',
    bool biometricOnly = false,
  }) async {
    try {
      final bool ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );
      return Result<bool>.success(ok);
    } on LocalAuthException catch (error, stackTrace) {
      return Result<bool>.failure(_mapAuthException(error, stackTrace));
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Biometric authentication failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<bool>.failure(
        AuthFailure(
          message: 'Could not verify it is you. Try again.',
          code: 'biometric',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Turns a [LocalAuthException] into a failure with an actionable message.
  ///
  /// The distinction that matters here is *recoverable by retrying* (a missed
  /// fingerprint) versus *recoverable only in Settings* (nothing enrolled,
  /// hardware locked out) — the app lock screen offers a different affordance
  /// for each.
  Failure _mapAuthException(LocalAuthException error, StackTrace stackTrace) {
    final String message = switch (error.code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled => 'Unlock cancelled.',
      LocalAuthExceptionCode.userRequestedFallback =>
        'Enter your PIN to continue.',
      LocalAuthExceptionCode.noCredentialsSet =>
        'Set a screen lock on your device to use the app lock.',
      LocalAuthExceptionCode.noBiometricsEnrolled =>
        'No biometrics are enrolled. Add one in your device settings.',
      LocalAuthExceptionCode.noBiometricHardware =>
        'This device does not support biometric unlock.',
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
        'The sensor is busy. Try again in a moment.',
      LocalAuthExceptionCode.temporaryLockout =>
        'Too many attempts. Wait a moment and try again.',
      LocalAuthExceptionCode.biometricLockout =>
        'Biometric unlock is locked. Use your device PIN instead.',
      LocalAuthExceptionCode.timeout => 'The unlock prompt timed out.',
      LocalAuthExceptionCode.authInProgress =>
        'An unlock prompt is already open.',
      LocalAuthExceptionCode.uiUnavailable ||
      LocalAuthExceptionCode.deviceError ||
      LocalAuthExceptionCode.unknownError =>
        'Could not verify it is you. Try again.',
    };

    if (error.code == LocalAuthExceptionCode.userCanceled ||
        error.code == LocalAuthExceptionCode.systemCanceled) {
      return CancelledFailure(
        message: message,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    AppLogger.warn(
      'Biometric authentication rejected: ${error.code}',
      error: error,
      stackTrace: stackTrace,
    );

    return AuthFailure(
      message: message,
      code: 'biometric_${error.code.name}',
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
