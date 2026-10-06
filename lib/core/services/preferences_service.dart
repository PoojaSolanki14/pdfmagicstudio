import 'package:shared_preferences/shared_preferences.dart';

/// Typed facade over `SharedPreferences`.
///
/// Every read supplies a default, so a fresh install and a corrupted store
/// behave identically instead of throwing at some unrelated call site.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  /// Resolved once during bootstrap and injected through Riverpod.
  static Future<PreferencesService> create() async =>
      PreferencesService(await SharedPreferences.getInstance());

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  bool getBool(String key, {bool defaultValue = false}) =>
      _prefs.getBool(key) ?? defaultValue;

  Future<void> setBool(String key, {required bool value}) =>
      _prefs.setBool(key, value);

  int getInt(String key, {int defaultValue = 0}) =>
      _prefs.getInt(key) ?? defaultValue;

  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  double getDouble(String key, {double defaultValue = 0}) =>
      _prefs.getDouble(key) ?? defaultValue;

  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);

  List<String> getStringList(String key) =>
      _prefs.getStringList(key) ?? const <String>[];

  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  DateTime? getDateTime(String key) {
    final int? millis = _prefs.getInt(key);
    return millis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  Future<void> setDateTime(String key, DateTime value) =>
      _prefs.setInt(key, value.toUtc().millisecondsSinceEpoch);

  bool contains(String key) => _prefs.containsKey(key);

  Future<void> remove(String key) => _prefs.remove(key);

  /// Wipes non-sensitive preferences. Secure storage is cleared separately by
  /// `SecureStorageService.clear`, because signing out should not necessarily
  /// discard, say, the user's chosen theme.
  Future<void> clear() => _prefs.clear();
}
