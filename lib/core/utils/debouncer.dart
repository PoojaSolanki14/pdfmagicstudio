import 'dart:async';

/// Delays an action until [duration] has passed without another call.
///
/// Used by the search field so a query is not re-run on every keystroke, and by
/// the page-reorder grid so a drag does not write to Isar sixty times a second.
///
/// Callers must [dispose] — a pending timer holds its closure, and in a
/// controller that closure usually holds the controller.
class Debouncer {
  Debouncer({this.duration = const Duration(milliseconds: 320)});

  final Duration duration;
  Timer? _timer;

  bool get isPending => _timer?.isActive ?? false;

  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  /// Runs a pending action immediately — for when the user submits the field
  /// rather than waiting out the delay.
  void flush(void Function() action) {
    _timer?.cancel();
    _timer = null;
    action();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => cancel();
}

/// Runs an action at most once per [duration], executing the first call
/// immediately.
///
/// The right shape for progress callbacks streaming out of an isolate: the user
/// should see movement instantly, but sixty state writes a second is wasted
/// work.
class Throttler {
  Throttler({this.duration = const Duration(milliseconds: 100)});

  final Duration duration;
  DateTime? _lastRun;
  Timer? _trailing;

  void call(void Function() action) {
    final DateTime now = DateTime.now();
    final DateTime? last = _lastRun;

    if (last == null || now.difference(last) >= duration) {
      _lastRun = now;
      action();
      return;
    }

    // Schedule a trailing call so the final value is never dropped — which for
    // a progress bar would mean stopping at 97%.
    _trailing?.cancel();
    _trailing = Timer(duration - now.difference(last), () {
      _lastRun = DateTime.now();
      action();
    });
  }

  void dispose() {
    _trailing?.cancel();
    _trailing = null;
  }
}
