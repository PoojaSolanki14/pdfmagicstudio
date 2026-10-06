import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../error/failure.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';

/// The permissions this app actually asks for.
enum AppPermission { camera, photos, storage, notifications }

/// Runtime permission handling, with the Android version branching that makes
/// storage permissions genuinely awkward.
///
/// On Android 13+ there is no `READ_EXTERNAL_STORAGE` for media; on Android 11+
/// scoped storage means the Storage Access Framework (which `file_picker` uses)
/// needs no permission at all. Asking anyway produces a permanently-denied
/// result and a confused user, so this service resolves the SDK level first and
/// short-circuits where the permission does not exist.
class PermissionService {
  PermissionService([DeviceInfoPlugin? deviceInfo])
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;
  int? _androidSdkCache;

  Future<int> _androidSdk() async {
    if (!Platform.isAndroid) return 0;
    return _androidSdkCache ??= (await _deviceInfo.androidInfo).version.sdkInt;
  }

  /// Requests [permission], returning `Success(true)` when it is usable.
  Future<Result<bool>> request(AppPermission permission) async {
    try {
      final Permission? target = await _resolve(permission);

      // No OS-level permission exists for this capability on this platform.
      if (target == null) return const Result<bool>.success(true);

      PermissionStatus status = await target.status;
      if (status.isGranted || status.isLimited) {
        return const Result<bool>.success(true);
      }

      if (status.isPermanentlyDenied) {
        return Result<bool>.failure(
          PermissionFailure(
            message: _deniedMessage(permission),
            isPermanentlyDenied: true,
          ),
        );
      }

      status = await target.request();

      if (status.isGranted || status.isLimited) {
        return const Result<bool>.success(true);
      }

      return Result<bool>.failure(
        PermissionFailure(
          message: _deniedMessage(permission),
          isPermanentlyDenied: status.isPermanentlyDenied,
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Permission request failed for $permission',
        error: error,
        stackTrace: stackTrace,
      );
      return Result<bool>.failure(
        PermissionFailure(cause: error, stackTrace: stackTrace),
      );
    }
  }

  Future<bool> isGranted(AppPermission permission) async {
    final Permission? target = await _resolve(permission);
    if (target == null) return true;
    final PermissionStatus status = await target.status;
    return status.isGranted || status.isLimited;
  }

  /// Opens the OS settings page — the only recovery from a permanent denial.
  Future<bool> openSettings() => openAppSettings();

  /// Maps an app-level permission onto the platform permission that actually
  /// exists, or `null` when none is needed.
  Future<Permission?> _resolve(AppPermission permission) async {
    switch (permission) {
      case AppPermission.camera:
        return Permission.camera;

      case AppPermission.notifications:
        // Android 12 and below grant notifications at install time.
        if (Platform.isAndroid && await _androidSdk() < 33) return null;
        return Permission.notification;

      case AppPermission.photos:
        if (Platform.isIOS) return Permission.photos;
        // Android 13 split media permissions out of storage.
        if (await _androidSdk() >= 33) return Permission.photos;
        return Permission.storage;

      case AppPermission.storage:
        if (Platform.isIOS) return null; // Sandboxed; SAF-equivalent is free.
        // Android 11+ uses scoped storage; the document picker needs nothing.
        if (await _androidSdk() >= 30) return null;
        return Permission.storage;
    }
  }

  String _deniedMessage(AppPermission permission) => switch (permission) {
    AppPermission.camera =>
      'Camera access is needed to scan documents. Enable it in Settings.',
    AppPermission.photos =>
      'Photo access is needed to import images. Enable it in Settings.',
    AppPermission.storage =>
      'Storage access is needed to open and save files. Enable it in Settings.',
    AppPermission.notifications =>
      'Notifications are off. Enable them in Settings to get progress alerts.',
  };
}
