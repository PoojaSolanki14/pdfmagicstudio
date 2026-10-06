import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../logging/app_logger.dart';
import '../theme/app_colors.dart';

/// Local notifications for work that finishes while the user is elsewhere.
///
/// **Local only, and that is the whole design.** The notification anyone
/// actually wants from this app is "your 40-page OCR is done" — a fact this
/// device already knows. It needs no server, no token, and nothing leaves the
/// phone — Phase 12 removed the `firebase_messaging` dependency that had been
/// standing in for a push feature nobody had written.
///
/// **Only for work the user left.** A notification for a job that finished while
/// they were watching it finish is noise, and an app that buzzes for something
/// already on screen is one people turn notifications off for. Callers check
/// [shouldNotify] rather than posting unconditionally.
///
/// **Best-effort throughout.** Every method swallows its failures: a missing
/// notification is a cosmetic problem, and a job that succeeded must never be
/// reported as failed because the OS declined to show a banner.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _isInitialised = false;

  /// Android channel for finished jobs.
  ///
  /// Its own channel rather than the default, so a user who wants completion
  /// alerts but not anything else can say so in system settings — which is
  /// where people actually go to turn a specific noise off.
  static const String jobChannelId = 'pms_jobs';
  static const String jobChannelName = 'Finished jobs';
  static const String jobChannelDescription =
      'Tells you when a long operation finishes while you are in another app.';

  /// Brings the plugin up. Safe to call more than once.
  Future<void> initialise() async {
    if (_isInitialised) return;

    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          // A dedicated monochrome glyph, not the launcher icon. Android draws
          // the status-bar icon as a silhouette — every non-transparent pixel
          // becomes white — so pointing this at `@mipmap/ic_launcher`, which is
          // an opaque full-bleed square, puts a solid white rectangle in the
          // status bar. `ic_notification` is a page outline on transparency,
          // which is what that treatment expects.
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          // Permission is not requested here. Asking at start-up, before the
          // user has run anything, is the prompt everyone denies — it is
          // requested after the first long job instead, when the reason for it
          // is obvious.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _isInitialised = true;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Notifications could not be initialised',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Asks the OS for permission, returning whether it was granted.
  ///
  /// Called at the moment it makes sense — after a job long enough to walk away
  /// from — rather than on first launch.
  Future<bool> requestPermission() async {
    await initialise();

    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }

      final IOSFlutterLocalNotificationsPlugin? ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }

      return false;
    } catch (error) {
      AppLogger.debug('Notification permission request failed', data: error);
      return false;
    }
  }

  /// Posts a "that finished" notification.
  ///
  /// [id] keys the notification so a second run of the same tool replaces the
  /// first rather than stacking — a user who ran four compressions wants to know
  /// the last one finished, not to clear four banners.
  Future<void> showJobFinished({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialise();
    if (!_isInitialised) return;

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            jobChannelId,
            jobChannelName,
            channelDescription: jobChannelDescription,
            // Not `high`: this is information, not an interruption. A heads-up
            // banner that covers what someone is reading to say a background
            // job finished is worse than a quiet one in the shade.
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            category: AndroidNotificationCategory.progress,
            // Tints the silhouette and the app name in the shade. Without it
            // the notification is grey and belongs to nothing in particular.
            color: AppColors.launcherRed,
            colorized: false,
          ),
          iOS: DarwinNotificationDetails(presentSound: false),
        ),
      );
    } catch (error) {
      AppLogger.debug('Could not show a notification', data: error);
    }
  }

  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Nothing to cancel, or the plugin never came up. Neither is worth
      // surfacing.
    }
  }

  /// A stable id per tool, so repeat runs replace rather than stack.
  ///
  /// `hashCode` on a String is stable within a process but not across releases;
  /// that is fine here, because a notification only has to be unique among the
  /// ones currently on screen.
  static int idForTool(String toolId) => toolId.hashCode & 0x7fffffff;

  /// Whether a finished job is worth a notification.
  ///
  /// Two conditions, and both matter: the user has to have turned them on, and
  /// they have to have left. Notifying about something already on screen is the
  /// behaviour that gets an app's notifications disabled wholesale.
  static bool shouldNotify({
    required bool isEnabled,
    required bool isAppInForeground,
    required Duration jobDuration,
  }) {
    if (!isEnabled || isAppInForeground) return false;
    // Under this, the job finished about as fast as the user could switch away
    // and back — a banner for it is noise.
    return jobDuration >= minimumNotifiableDuration;
  }

  static const Duration minimumNotifiableDuration = Duration(seconds: 5);
}
