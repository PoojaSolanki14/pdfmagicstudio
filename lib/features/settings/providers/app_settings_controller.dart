import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/crash_reporting_service.dart';
import '../../../core/services/preferences_service.dart';

/// User-controlled application settings.
@immutable
class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.localeCode,
    this.hapticsEnabled = true,
    this.analyticsOptIn = true,
    this.crashReportingOptIn = true,
    this.appLockEnabled = false,
    this.appLockBiometric = true,
    this.notificationsEnabled = true,
    this.autoBackupEnabled = false,
    this.readerNightMode = false,
    this.readerKeepScreenOn = false,
  });

  final ThemeMode themeMode;

  /// BCP-47 code, or null to follow the device language.
  final String? localeCode;

  final bool hapticsEnabled;
  final bool analyticsOptIn;
  final bool crashReportingOptIn;
  final bool appLockEnabled;
  final bool appLockBiometric;
  final bool notificationsEnabled;
  final bool autoBackupEnabled;
  final bool readerNightMode;
  final bool readerKeepScreenOn;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? localeCode,
    bool clearLocale = false,
    bool? hapticsEnabled,
    bool? analyticsOptIn,
    bool? crashReportingOptIn,
    bool? appLockEnabled,
    bool? appLockBiometric,
    bool? notificationsEnabled,
    bool? autoBackupEnabled,
    bool? readerNightMode,
    bool? readerKeepScreenOn,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    localeCode: clearLocale ? null : (localeCode ?? this.localeCode),
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    analyticsOptIn: analyticsOptIn ?? this.analyticsOptIn,
    crashReportingOptIn: crashReportingOptIn ?? this.crashReportingOptIn,
    appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    appLockBiometric: appLockBiometric ?? this.appLockBiometric,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
    readerNightMode: readerNightMode ?? this.readerNightMode,
    readerKeepScreenOn: readerKeepScreenOn ?? this.readerKeepScreenOn,
  );

  @override
  List<Object?> get props => <Object?>[
    themeMode,
    localeCode,
    hapticsEnabled,
    analyticsOptIn,
    crashReportingOptIn,
    appLockEnabled,
    appLockBiometric,
    notificationsEnabled,
    autoBackupEnabled,
    readerNightMode,
    readerKeepScreenOn,
  ];
}

/// Reads settings from preferences on build and writes through on every change.
///
/// State is updated before the disk write is awaited so the UI never lags a
/// toggle. A failed write is not worth blocking on: preferences are best-effort
/// by nature, and the in-memory value stays authoritative for the session.
class AppSettingsController extends Notifier<AppSettings> {
  PreferencesService get _prefs => ref.read(preferencesServiceProvider);

  @override
  AppSettings build() {
    final PreferencesService prefs = ref.read(preferencesServiceProvider);
    final AppSettings settings = AppSettings(
      themeMode: _themeModeFrom(prefs.getString(StorageKeys.themeMode)),
      localeCode: prefs.getString(StorageKeys.localeCode),
      hapticsEnabled: prefs.getBool('settings.haptics', defaultValue: true),
      analyticsOptIn: prefs.getBool(
        StorageKeys.analyticsOptIn,
        defaultValue: true,
      ),
      crashReportingOptIn: prefs.getBool(
        StorageKeys.crashReportingOptIn,
        defaultValue: true,
      ),
      appLockEnabled: prefs.getBool(StorageKeys.appLockEnabled),
      appLockBiometric: prefs.getBool(
        StorageKeys.appLockBiometric,
        defaultValue: true,
      ),
      notificationsEnabled: prefs.getBool(
        StorageKeys.notificationsEnabled,
        defaultValue: true,
      ),
      autoBackupEnabled: prefs.getBool(StorageKeys.autoBackupEnabled),
      readerNightMode: prefs.getBool(StorageKeys.readerNightMode),
      readerKeepScreenOn: prefs.getBool(StorageKeys.readerKeepScreenOn),
    );

    // Apply the persisted preferences to the services that own the behaviour.
    ref.read(hapticServiceProvider).isEnabled = settings.hapticsEnabled;
    return settings;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(StorageKeys.themeMode, mode.name);
  }

  Future<void> setLocale(String? code) async {
    state = state.copyWith(localeCode: code, clearLocale: code == null);
    if (code == null) {
      await _prefs.remove(StorageKeys.localeCode);
    } else {
      await _prefs.setString(StorageKeys.localeCode, code);
    }
  }

  Future<void> setHaptics({required bool enabled}) async {
    state = state.copyWith(hapticsEnabled: enabled);
    ref.read(hapticServiceProvider).isEnabled = enabled;
    await _prefs.setBool('settings.haptics', value: enabled);
  }

  Future<void> setAnalyticsOptIn({required bool enabled}) async {
    state = state.copyWith(analyticsOptIn: enabled);
    final AnalyticsService analytics = ref.read(analyticsServiceProvider);
    await analytics.setOptIn(optedIn: enabled);
    await _prefs.setBool(StorageKeys.analyticsOptIn, value: enabled);
  }

  Future<void> setCrashReportingOptIn({required bool enabled}) async {
    state = state.copyWith(crashReportingOptIn: enabled);
    final CrashReportingService crash = ref.read(crashReportingServiceProvider);
    await crash.setOptIn(optedIn: enabled);
    await _prefs.setBool(StorageKeys.crashReportingOptIn, value: enabled);
  }

  Future<void> setAppLock({required bool enabled}) async {
    state = state.copyWith(appLockEnabled: enabled);
    await _prefs.setBool(StorageKeys.appLockEnabled, value: enabled);
  }

  Future<void> setAppLockBiometric({required bool enabled}) async {
    state = state.copyWith(appLockBiometric: enabled);
    await _prefs.setBool(StorageKeys.appLockBiometric, value: enabled);
  }

  Future<void> setNotifications({required bool enabled}) async {
    state = state.copyWith(notificationsEnabled: enabled);
    await _prefs.setBool(StorageKeys.notificationsEnabled, value: enabled);
  }

  Future<void> setAutoBackup({required bool enabled}) async {
    state = state.copyWith(autoBackupEnabled: enabled);
    await _prefs.setBool(StorageKeys.autoBackupEnabled, value: enabled);
  }

  Future<void> setReaderNightMode({required bool enabled}) async {
    state = state.copyWith(readerNightMode: enabled);
    await _prefs.setBool(StorageKeys.readerNightMode, value: enabled);
  }

  Future<void> setReaderKeepScreenOn({required bool enabled}) async {
    state = state.copyWith(readerKeepScreenOn: enabled);
    await _prefs.setBool(StorageKeys.readerKeepScreenOn, value: enabled);
  }

  static ThemeMode _themeModeFrom(String? name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

final NotifierProvider<AppSettingsController, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
      name: 'appSettings',
    );

/// Narrow selector so a theme change does not rebuild widgets that only care
/// about, say, the haptics flag.
final Provider<ThemeMode> themeModeProvider = Provider<ThemeMode>(
  (Ref ref) =>
      ref.watch(appSettingsProvider.select((AppSettings s) => s.themeMode)),
  name: 'themeMode',
);
