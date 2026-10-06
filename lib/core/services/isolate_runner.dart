import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../error/error_mapper.dart';
import '../error/failure.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';

/// A progress report from a background job, in the range 0.0–1.0.
@immutable
class JobProgress {
  const JobProgress({
    required this.fraction,
    this.label,
    this.step,
    this.total,
  });

  final double fraction;
  final String? label;
  final int? step;
  final int? total;

  static const JobProgress indeterminate = JobProgress(fraction: -1);

  bool get isIndeterminate => fraction < 0;

  int get percent => (fraction.clamp(0, 1) * 100).round();
}

/// The message an isolate entry point receives.
@immutable
class IsolateJob<A> {
  const IsolateJob({required this.argument, required this.progressPort});

  final A argument;

  /// Send [JobProgress] here to drive the UI. Null when nobody is listening.
  final SendPort? progressPort;

  void report(JobProgress progress) => progressPort?.send(progress);
}

/// Runs heavy PDF work off the UI thread.
///
/// Every PDF operation in this app is CPU-bound and can take seconds on a large
/// document. Running one on the platform thread drops frames and, past a few
/// seconds, trips Android's ANR watchdog. So:
///
///  * [run] is the simple case — `compute`-style, no progress;
///  * [runWithProgress] spawns a real isolate with a `ReceivePort`, which is
///    what long operations (compress, OCR, batch) need so the progress bar
///    moves instead of sitting at zero;
///  * both convert a throw inside the isolate into a [Failure], because an
///    uncaught isolate error would otherwise take down the whole isolate group
///    with a stack trace the user can do nothing with.
///
/// The callback passed to either method must be a top-level or static function
/// and its argument must be sendable — closures over `BuildContext`, `Isar`
/// handles or plugin objects will fail at the port boundary.
abstract final class IsolateRunner {
  /// Fire-and-forget background execution with no progress channel.
  static Future<Result<R>> run<A, R>(
    ComputeCallback<A, R> callback,
    A argument, {
    String? debugLabel,
  }) async {
    try {
      final R value = await compute(callback, argument, debugLabel: debugLabel);
      return Result<R>.success(value);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Isolate job "${debugLabel ?? callback.runtimeType}" failed',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<R>.failure(ErrorMapper.map(error, stackTrace));
    }
  }

  /// Background execution that streams [JobProgress] back to the caller.
  ///
  /// [onProgress] is invoked on the main isolate, so it may safely update
  /// Riverpod state.
  static Future<Result<R>> runWithProgress<A, R>(
    FutureOr<R> Function(IsolateJob<A> job) entryPoint,
    A argument, {
    void Function(JobProgress progress)? onProgress,
    String debugLabel = 'pdf-job',
  }) async {
    final ReceivePort resultPort = ReceivePort();
    final ReceivePort errorPort = ReceivePort();
    final ReceivePort exitPort = ReceivePort();
    final ReceivePort progressPort = ReceivePort();

    final Completer<Result<R>> completer = Completer<Result<R>>();

    late final StreamSubscription<dynamic> progressSub;
    late final StreamSubscription<dynamic> resultSub;
    late final StreamSubscription<dynamic> errorSub;
    late final StreamSubscription<dynamic> exitSub;

    Future<void> cleanUp() async {
      await progressSub.cancel();
      await resultSub.cancel();
      await errorSub.cancel();
      await exitSub.cancel();
      progressPort.close();
      resultPort.close();
      errorPort.close();
      exitPort.close();
    }

    progressSub = progressPort.listen((dynamic message) {
      if (message is JobProgress) onProgress?.call(message);
    });

    resultSub = resultPort.listen((dynamic message) {
      if (completer.isCompleted) return;
      completer.complete(Result<R>.success(message as R));
    });

    errorSub = errorPort.listen((dynamic message) {
      if (completer.isCompleted) return;
      // Isolate error messages arrive as [errorString, stackTraceString].
      final List<dynamic> pair = message as List<dynamic>;
      final Object error = pair.first as Object;
      final StackTrace stackTrace = pair.length > 1 && pair[1] != null
          ? StackTrace.fromString(pair[1].toString())
          : StackTrace.current;
      AppLogger.error(
        'Isolate "$debugLabel" threw',
        error: error,
        stackTrace: stackTrace,
      );
      completer.complete(Result<R>.failure(ErrorMapper.map(error, stackTrace)));
    });

    exitSub = exitPort.listen((dynamic _) {
      // An exit without a result means the isolate was killed mid-flight.
      if (completer.isCompleted) return;
      completer.complete(
        Result<R>.failure(
          const UnknownFailure(
            message: 'The operation stopped unexpectedly.',
            code: 'isolate_exit',
          ),
        ),
      );
    });

    Isolate? isolate;
    try {
      isolate = await Isolate.spawn<_IsolatePayload<A, R>>(
        _isolateEntry<A, R>,
        _IsolatePayload<A, R>(
          entryPoint: entryPoint,
          argument: argument,
          resultPort: resultPort.sendPort,
          progressPort: progressPort.sendPort,
        ),
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
        errorsAreFatal: true,
        debugName: debugLabel,
      );
      return await completer.future;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Could not spawn isolate "$debugLabel"',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<R>.failure(ErrorMapper.map(error, stackTrace));
    } finally {
      isolate?.kill(priority: Isolate.beforeNextEvent);
      await cleanUp();
    }
  }
}

@immutable
class _IsolatePayload<A, R> {
  const _IsolatePayload({
    required this.entryPoint,
    required this.argument,
    required this.resultPort,
    required this.progressPort,
  });

  final FutureOr<R> Function(IsolateJob<A> job) entryPoint;
  final A argument;
  final SendPort resultPort;
  final SendPort progressPort;
}

Future<void> _isolateEntry<A, R>(_IsolatePayload<A, R> payload) async {
  final R value = await payload.entryPoint(
    IsolateJob<A>(
      argument: payload.argument,
      progressPort: payload.progressPort,
    ),
  );
  payload.resultPort.send(value);
}
