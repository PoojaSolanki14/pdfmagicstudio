import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../error/failure.dart';
import '../logging/app_logger.dart';

/// Crash and non-fatal error reporting.
///
/// Mirrors `AnalyticsService`'s guards: disabled when Firebase is unconfigured,
/// when telemetry is off for the build, or when the user has opted out.
///
/// Failures the app already handles gracefully — a wrong PDF password, a denied
/// permission, a cancelled picker — are *not* reported. Recording them would
/// bury the genuine defects under thousands of expected events.
class CrashReportingService {
  CrashReportingService({required bool isFirebaseAvailable})
    : _enabled = isFirebaseAvailable && AppConfig.telemetryEnabled,
      _crashlytics = isFirebaseAvailable ? FirebaseCrashlytics.instance : null;

  final bool _enabled;
  final FirebaseCrashlytics? _crashlytics;
  bool _userOptedIn = true;

  static const Set<String> _expectedFailureCodes = <String>{
    'cancelled',
    'permission',
    'validation',
    'pdf_password',
    'premium_required',
    'network',
    'timeout',
  };

  bool get isActive => _enabled && _userOptedIn;

  Future<void> initialise() async {
    if (_crashlytics == null) return;
    await _crashlytics.setCrashlyticsCollectionEnabled(isActive);
  }

  Future<void> setOptIn({required bool optedIn}) async {
    _userOptedIn = optedIn;
    if (_crashlytics == null) return;
    await _crashlytics.setCrashlyticsCollectionEnabled(_enabled && optedIn);
  }

  Future<void> setUserId(String? id) async {
    if (!isActive || _crashlytics == null) return;
    await _crashlytics.setUserIdentifier(id ?? '');
  }

  /// Breadcrumb attached to the next crash report.
  Future<void> log(String message) async {
    if (!isActive || _crashlytics == null) return;
    await _crashlytics.log(message);
  }

  Future<void> setCustomKey(String key, Object value) async {
    if (!isActive || _crashlytics == null) return;
    await _crashlytics.setCustomKey(key, value);
  }

  /// Reports an uncaught error. Always called from the zone/Flutter handlers
  /// installed in `bootstrap.dart`.
  Future<void> recordFatal(Object error, StackTrace stackTrace) async {
    AppLogger.fatal('Uncaught error', error: error, stackTrace: stackTrace);
    if (!isActive || _crashlytics == null) return;
    await _crashlytics.recordError(error, stackTrace, fatal: true);
  }

  /// Reports a handled [Failure], unless it is one of the expected kinds.
  Future<void> recordFailure(Failure failure, [StackTrace? stackTrace]) async {
    if (_expectedFailureCodes.contains(failure.code)) return;
    if (failure.code.startsWith('auth_') || failure.code == 'permission') {
      return;
    }

    AppLogger.error(
      'Handled failure: ${failure.code}',
      error: failure.cause ?? failure,
      stackTrace: stackTrace ?? failure.stackTrace,
    );

    if (!isActive || _crashlytics == null) return;
    await _crashlytics.recordError(
      failure.cause ?? failure,
      stackTrace ?? failure.stackTrace,
      reason: failure.message,
      information: <Object>['code: ${failure.code}'],
      fatal: false,
    );
  }

  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    if (!isActive || _crashlytics == null) {
      FlutterError.presentError(details);
      return;
    }
    await _crashlytics.recordFlutterError(details);
  }
}
