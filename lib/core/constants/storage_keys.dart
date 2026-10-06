/// Keys for `SharedPreferences` and `FlutterSecureStorage`.
///
/// Centralised so a typo cannot silently create a second, empty setting, and so
/// a migration can enumerate everything the app has ever written.
abstract final class StorageKeys {
  // --- SharedPreferences (non-sensitive) -------------------------------------

  static const String themeMode = 'settings.theme_mode';
  static const String dynamicColour = 'settings.dynamic_colour';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingComplete = 'app.onboarding_complete';
  static const String lastVersionSeen = 'app.last_version_seen';
  static const String launchCount = 'app.launch_count';
  static const String firstLaunchAt = 'app.first_launch_at';
  static const String reviewPromptShownAt = 'app.review_prompt_shown_at';
  static const String defaultSortOrder = 'files.default_sort_order';
  static const String defaultViewMode = 'files.default_view_mode';
  static const String readerScrollDirection = 'reader.scroll_direction';
  static const String readerNightMode = 'reader.night_mode';
  static const String readerKeepScreenOn = 'reader.keep_screen_on';
  static const String analyticsOptIn = 'privacy.analytics_opt_in';
  static const String crashReportingOptIn = 'privacy.crash_reporting_opt_in';
  static const String appLockEnabled = 'security.app_lock_enabled';
  static const String appLockBiometric = 'security.app_lock_biometric';
  static const String autoBackupEnabled = 'backup.auto_enabled';
  static const String lastBackupAt = 'backup.last_at';
  static const String notificationsEnabled = 'notifications.enabled';
  static const String dailyOperationCount = 'quota.daily_operation_count';
  static const String dailyOperationDate = 'quota.daily_operation_date';

  // --- Secure storage (sensitive) -------------------------------------------

  static const String appLockPin = 'secure.app_lock_pin';
  static const String cloudTokenPrefix = 'secure.cloud_token.';
  static const String premiumReceipt = 'secure.premium_receipt';
  static const String pdfPasswordCachePrefix = 'secure.pdf_password.';

  /// Namespaced key for a cloud provider's OAuth token.
  static String cloudToken(String providerId) => '$cloudTokenPrefix$providerId';

  /// Namespaced key for a remembered password of an encrypted PDF.
  static String pdfPassword(String fileHash) =>
      '$pdfPasswordCachePrefix$fileHash';
}
