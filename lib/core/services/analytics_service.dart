import 'package:firebase_analytics/firebase_analytics.dart';

import '../config/app_config.dart';
import '../logging/app_logger.dart';

/// Product analytics.
///
/// Two guards are applied before anything leaves the device:
///  * [_enabled] — false when Firebase is unconfigured or telemetry is off for
///    this build, which is what keeps a fresh clone and every debug session
///    from writing to the production property;
///  * [_userOptedIn] — the privacy switch in Settings, which the user controls.
///
/// No file names, paths or document contents are ever sent. Events carry tool
/// ids, counts and durations only.
class AnalyticsService {
  AnalyticsService({required bool isFirebaseAvailable})
    : _enabled = isFirebaseAvailable && AppConfig.telemetryEnabled,
      _analytics = isFirebaseAvailable ? FirebaseAnalytics.instance : null;

  final bool _enabled;
  final FirebaseAnalytics? _analytics;
  bool _userOptedIn = true;

  bool get isActive => _enabled && _userOptedIn;

  FirebaseAnalyticsObserver? get navigatorObserver => _analytics == null
      ? null
      : FirebaseAnalyticsObserver(analytics: _analytics);

  Future<void> setOptIn({required bool optedIn}) async {
    _userOptedIn = optedIn;
    if (_analytics == null) return;
    await _analytics.setAnalyticsCollectionEnabled(_enabled && optedIn);
  }

  Future<void> setUserId(String? id) async {
    if (!isActive) return;
    await _guard(() => _analytics!.setUserId(id: id));
  }

  Future<void> setUserProperty(String name, String? value) async {
    if (!isActive) return;
    await _guard(() => _analytics!.setUserProperty(name: name, value: value));
  }

  Future<void> logScreen(String screenName) async {
    if (!isActive) return;
    await _guard(() => _analytics!.logScreenView(screenName: screenName));
  }

  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    if (!isActive) {
      AppLogger.debug('analytics(skipped): $name', data: parameters);
      return;
    }
    await _guard(
      () => _analytics!.logEvent(name: name, parameters: parameters),
    );
  }

  // --- Domain events ---------------------------------------------------------

  Future<void> logToolOpened(String toolId) =>
      logEvent('tool_opened', <String, Object>{'tool_id': toolId});

  Future<void> logToolCompleted(
    String toolId, {
    required Duration duration,
    required int fileCount,
    int? inputBytes,
    int? outputBytes,
  }) => logEvent('tool_completed', <String, Object>{
    'tool_id': toolId,
    'duration_ms': duration.inMilliseconds,
    'file_count': fileCount,
    'input_bytes': ?inputBytes,
    'output_bytes': ?outputBytes,
  });

  Future<void> logToolFailed(String toolId, String failureCode) => logEvent(
    'tool_failed',
    <String, Object>{'tool_id': toolId, 'failure_code': failureCode},
  );

  Future<void> logPaywallShown(String source) =>
      logEvent('paywall_shown', <String, Object>{'source': source});

  Future<void> logSignIn(String method) =>
      logEvent('login', <String, Object>{'method': method});

  /// Analytics must never be the reason a user-facing action fails.
  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Analytics call failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
