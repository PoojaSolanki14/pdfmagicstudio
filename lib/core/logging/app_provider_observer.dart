import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/error_mapper.dart';
import '../error/failure.dart';
import 'app_logger.dart';

/// Observes every provider in the app.
///
/// Two jobs:
///  * in debug, print a readable trace of state transitions so a broken screen
///    can be diagnosed without sprinkling prints through controllers;
///  * in every build, funnel provider errors into the crash reporter, because a
///    provider that throws during `build` would otherwise fail silently behind
///    an `AsyncValue.error` that some widget may never render.
final class AppProviderObserver extends ProviderObserver {
  AppProviderObserver({required this.onProviderError});

  /// Invoked for every provider failure. Wired to `CrashReportingService` in
  /// `bootstrap.dart`.
  final void Function(Failure failure, StackTrace stackTrace) onProviderError;

  @override
  void didAddProvider(ProviderObserverContext context, Object? value) {
    if (kDebugMode) {
      AppLogger.trace('[+] ${_name(context)}');
    }
  }

  @override
  void didUpdateProvider(
    ProviderObserverContext context,
    Object? previousValue,
    Object? newValue,
  ) {
    if (kDebugMode) {
      AppLogger.trace('[~] ${_name(context)} -> ${_truncate(newValue)}');
    }
  }

  @override
  void didDisposeProvider(ProviderObserverContext context) {
    if (kDebugMode) {
      AppLogger.trace('[-] ${_name(context)}');
    }
  }

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    final Failure failure = ErrorMapper.map(error, stackTrace);
    AppLogger.error(
      'Provider failed: ${_name(context)}',
      error: error,
      stackTrace: stackTrace,
    );
    onProviderError(failure, stackTrace);
  }

  String _name(ProviderObserverContext context) =>
      context.provider.name ?? context.provider.runtimeType.toString();

  String _truncate(Object? value) {
    final String raw = value.toString();
    return raw.length <= 120 ? raw : '${raw.substring(0, 120)}…';
  }
}
