import 'package:flutter/foundation.dart';

/// Drives GoRouter's `refreshListenable`.
///
/// GoRouter only re-evaluates `redirect` when its listenable notifies. The
/// redirect in `app_router.dart` reads several providers, so *every one of them*
/// must be able to trigger a re-evaluation — otherwise the router can settle on
/// a decision made from stale state and never revisit it.
///
/// This is deliberately a bare notifier rather than a stream adapter. An adapter
/// would have to open its own subscription to the source, which is a different
/// subscription from the one the provider uses: the two have no ordering
/// guarantee, so the refresh can fire before the provider has published the
/// value the redirect is about to read. Feeding this from `ref.listen` on the
/// providers themselves removes that race entirely — the notification happens
/// because the provider's state changed, after it changed.
class RouterRefreshNotifier extends ChangeNotifier {
  bool _disposed = false;

  /// Ask the router to re-run its redirect.
  void refresh() {
    // `ref.listen` callbacks can outlive the provider by a microtask during a
    // hot restart; notifying a disposed ChangeNotifier throws.
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
