import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../logging/app_logger.dart';

/// Keychain / EncryptedSharedPreferences-backed storage for anything that would
/// be damaging to leak: app-lock PINs, cloud OAuth tokens, purchase receipts and
/// remembered PDF passwords.
///
/// Reads are defensive: a keystore can be invalidated by a biometric enrolment
/// change or an OS restore, and the right response is to treat the value as
/// absent rather than to crash the launch sequence.
class SecureStorageService {
  SecureStorageService([FlutterSecureStorage? storage])
    : _storage = storage ?? _defaultStorage;

  final FlutterSecureStorage _storage;

  // Android ciphers are handled by the plugin itself as of v10 — the old
  // `encryptedSharedPreferences` flag is deprecated and ignored.
  static const FlutterSecureStorage _defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Secure read failed for "$key"; treating as absent',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Secure write failed for "$key"',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Secure delete failed for "$key"',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<bool> contains(String key) async => (await read(key)) != null;

  /// Removes every key sharing [prefix] — used to drop all cached PDF passwords
  /// or all cloud tokens at once.
  Future<void> deleteByPrefix(String prefix) async {
    try {
      final Map<String, String> all = await _storage.readAll();
      for (final String key in all.keys) {
        if (key.startsWith(prefix)) {
          await _storage.delete(key: key);
        }
      }
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Secure prefix delete failed for "$prefix"',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> clear() async {
    try {
      await _storage.deleteAll();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'Secure clear failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
