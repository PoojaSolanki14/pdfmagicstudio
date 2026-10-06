import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/connectivity_service.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../settings/providers/app_settings_controller.dart';
import '../domain/backup.dart';
import '../domain/backup_run.dart';
import 'backup_providers.dart';

/// Why an automatic pass did not happen.
///
/// Returned rather than logged as a string, so the reason is a value a test can
/// assert on. Every one of these is a legitimate outcome — the automatic pass is
/// opportunistic by design and skipping is its ordinary behaviour.
enum AutoBackupSkip {
  /// This build has no backup service.
  notConfigured,

  /// The user has not turned it on.
  disabled,

  /// Guest or anonymous: nothing durable to back up to.
  noAccount,

  offline,

  /// On cellular or a hotspot. The setting says "when you are on Wi-Fi", and a
  /// silent upload of a few hundred megabytes on someone's data plan is the
  /// kind of thing that ends up in a support email.
  metered,

  /// Ran recently enough that another pass would only cost battery.
  tooSoon,

  /// A pass — automatic, or one the user started — is already going.
  busy,

  /// Nothing had changed.
  nothingToDo,
}

/// Runs a backup in the background when the conditions are right.
///
/// **Upload only, always.** Pulling forty documents onto a device because it
/// woke up is a surprise, not a feature; the automatic pass only ever sends.
/// Restoring is something the user asks for, on a screen that says what it will
/// do before it does it.
///
/// **Opportunistic, not scheduled.** There is no `WorkManager` or
/// `BGTaskScheduler` behind this: it fires when the app is opened or resumed,
/// which means a phone that never opens the app never backs up. That is a real
/// limitation and the honest one to have — a true background scheduler is a
/// native integration with its own permissions and its own failure mode on every
/// OEM's battery saver. What is here works and does not pretend to be more.
///
/// **Silent in both directions.** It shows no dialog, blocks nothing, and logs a
/// failure rather than surfacing it. Someone who did not ask for this pass
/// should not be interrupted by it; the backup screen is where state is
/// reported.
class AutoBackupService {
  AutoBackupService(this._ref);

  final Ref _ref;

  /// Below this, another pass would spend battery and radio to discover that
  /// nothing has changed.
  static const Duration minimumInterval = Duration(hours: 6);

  /// Guards against resume firing twice — Android delivers one when a
  /// permission dialog closes — since two overlapping passes would both upload
  /// the same document.
  bool _inFlight = false;

  /// Runs a pass if everything lines up. Returns null when it ran, or the
  /// reason it did not.
  Future<AutoBackupSkip?> runIfDue() async {
    final AutoBackupSkip? blocked = _settingsBlocker();
    if (blocked != null) return blocked;

    // Left until last: each of these costs a platform channel round trip, and
    // there is no point asking about the network for a user who has the feature
    // switched off.
    final AutoBackupSkip? unreachable = await _networkBlocker();
    if (unreachable != null) return unreachable;

    _inFlight = true;
    try {
      final BackupController controller = _ref.read(backupRunProvider.notifier);

      await controller.setDirection(BackupDirection.upload);
      await controller.plan();

      final BackupRun planned = _ref.read(backupRunProvider);
      if (planned.failure != null || planned.plan.isEmpty) {
        // The timestamp is still recorded when the check simply found nothing:
        // re-checking every time the user switches away and back is pointless
        // work. A failed check is not recorded, so it is retried on the next
        // resume rather than waiting out the interval.
        if (planned.failure == null) await _recordCheck();
        return AutoBackupSkip.nothingToDo;
      }

      final BackupRun finished = await controller.run();
      AppLogger.info('Automatic backup: ${finished.summary.describe()}');
      return null;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Automatic backup did not complete',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    } finally {
      _inFlight = false;
    }
  }

  /// Whether enough time has passed since [lastRunAt].
  ///
  /// Static and pure so the interval rule is testable without preferences, a
  /// clock or an account.
  static bool isDue(DateTime? lastRunAt, DateTime now) {
    if (lastRunAt == null) return true;
    // A clock that moved backwards — a timezone change, a manual correction —
    // must not lock backup out until the future catches up.
    if (lastRunAt.isAfter(now)) return true;
    return now.difference(lastRunAt) >= minimumInterval;
  }

  AutoBackupSkip? _settingsBlocker() {
    if (_inFlight) return AutoBackupSkip.busy;

    if (!_ref.read(backupAvailableProvider)) {
      return AutoBackupSkip.notConfigured;
    }
    if (!_ref.read(appSettingsProvider).autoBackupEnabled) {
      return AutoBackupSkip.disabled;
    }

    final AppUser? user = _ref.read(currentUserProvider);
    if (user == null || !user.canSync) return AutoBackupSkip.noAccount;

    if (_ref.read(backupRunProvider).isBusy) return AutoBackupSkip.busy;

    final DateTime? lastRun = _ref
        .read(preferencesServiceProvider)
        .getDateTime(StorageKeys.lastBackupAt);

    return isDue(lastRun, DateTime.now()) ? null : AutoBackupSkip.tooSoon;
  }

  Future<AutoBackupSkip?> _networkBlocker() async {
    final ConnectivityService connectivity = _ref.read(
      connectivityServiceProvider,
    );
    if (!await connectivity.isOnline) return AutoBackupSkip.offline;
    if (await connectivity.isMetered) return AutoBackupSkip.metered;
    return null;
  }

  Future<void> _recordCheck() => _ref
      .read(preferencesServiceProvider)
      .setDateTime(StorageKeys.lastBackupAt, DateTime.now());
}

final Provider<AutoBackupService> autoBackupServiceProvider =
    Provider<AutoBackupService>(
      AutoBackupService.new,
      name: 'autoBackupService',
    );
