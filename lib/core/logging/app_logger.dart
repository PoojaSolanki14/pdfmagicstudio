import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Application-wide logger.
///
/// In release builds only warnings and above are emitted to the console, and
/// every `error`/`fatal` call is additionally forwarded to Crashlytics by
/// `CrashReportingService`. Nothing in the app should call `print` or
/// `debugPrint` directly.
abstract final class AppLogger {
  static final Logger _logger = Logger(
    filter: _EnvironmentFilter(),
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 8,
      lineLength: 100,
      colors: !kReleaseMode,
      printEmojis: !kReleaseMode,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
    output: ConsoleOutput(),
  );

  static void trace(String message, {Object? data}) =>
      _logger.t(_compose(message, data));

  static void debug(String message, {Object? data}) =>
      _logger.d(_compose(message, data));

  static void info(String message, {Object? data}) =>
      _logger.i(_compose(message, data));

  static void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      _logger.w(message, error: error, stackTrace: stackTrace);

  static void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _logger.e(message, error: error, stackTrace: stackTrace);

  static void fatal(String message, {Object? error, StackTrace? stackTrace}) =>
      _logger.f(message, error: error, stackTrace: stackTrace);

  static String _compose(String message, Object? data) =>
      data == null ? message : '$message  $data';
}

/// Verbose in debug and profile, warnings-and-above in release.
class _EnvironmentFilter extends LogFilter {
  @override
  bool shouldLog(LogEvent event) {
    if (kReleaseMode) return event.level.index >= Level.warning.index;
    return event.level.index >= Level.debug.index;
  }
}
