import 'package:flutter/services.dart';

/// Semantic haptics.
///
/// Widgets ask for meaning ("this succeeded") rather than intensity, so the
/// feel of the app stays consistent and can be muted from one place when the
/// user turns haptics off.
class HapticService {
  /// Mirrors the user's "haptic feedback" setting; written by
  /// `AppSettingsController` whenever that toggle changes.
  bool isEnabled = true;

  bool get _enabled => isEnabled;

  /// Tapping a tile, toggling a chip.
  Future<void> selection() async {
    if (!_enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Committing an action — starting a job, confirming a dialog.
  Future<void> impact() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// Picking a page up in a reorder list.
  Future<void> lift() async {
    if (!_enabled) return;
    await HapticFeedback.lightImpact();
  }

  /// An operation finished successfully.
  Future<void> success() async {
    if (!_enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// An operation failed or input was rejected.
  Future<void> error() async {
    if (!_enabled) return;
    await HapticFeedback.heavyImpact();
  }
}
