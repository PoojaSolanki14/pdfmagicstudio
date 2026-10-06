import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/isar_service.dart';
import '../services/analytics_service.dart';
import '../services/app_info_service.dart';
import '../services/biometric_service.dart';
import '../services/connectivity_service.dart';
import '../services/crash_reporting_service.dart';
import '../services/file_system_service.dart';
import '../services/haptic_service.dart';
import '../services/notification_service.dart';
import '../services/permission_service.dart';
import '../services/preferences_service.dart';
import '../services/secure_storage_service.dart';
import '../services/share_service.dart';

/// Providers for services that must be constructed asynchronously during
/// bootstrap.
///
/// Each throws if read before `bootstrap.dart` overrides it. That is
/// deliberate: the alternative — an `AsyncValue` on every one of these — would
/// force every consumer to handle a loading state that, by construction, can
/// never be observed, because the app does not call `runApp` until they are all
/// resolved.
Never _mustOverride(String name) => throw UnimplementedError(
  '$name was read before bootstrap completed. It must be supplied via a '
  'ProviderScope override in bootstrap.dart.',
);

// ---------------------------------------------------------------------------
// Bootstrap-supplied
// ---------------------------------------------------------------------------

final Provider<PreferencesService> preferencesServiceProvider =
    Provider<PreferencesService>(
      (Ref ref) => _mustOverride('preferencesServiceProvider'),
      name: 'preferencesService',
    );

final Provider<FileSystemService> fileSystemServiceProvider =
    Provider<FileSystemService>(
      (Ref ref) => _mustOverride('fileSystemServiceProvider'),
      name: 'fileSystemService',
    );

final Provider<IsarService> isarServiceProvider = Provider<IsarService>(
  (Ref ref) => _mustOverride('isarServiceProvider'),
  name: 'isarService',
);

final Provider<AnalyticsService> analyticsServiceProvider =
    Provider<AnalyticsService>(
      (Ref ref) => _mustOverride('analyticsServiceProvider'),
      name: 'analyticsService',
    );

final Provider<CrashReportingService> crashReportingServiceProvider =
    Provider<CrashReportingService>(
      (Ref ref) => _mustOverride('crashReportingServiceProvider'),
      name: 'crashReportingService',
    );

/// True when Firebase initialised successfully. Feature code should branch on
/// this rather than assuming a `FirebaseApp` exists.
final Provider<bool> firebaseAvailableProvider = Provider<bool>(
  (Ref ref) => _mustOverride('firebaseAvailableProvider'),
  name: 'firebaseAvailable',
);

// ---------------------------------------------------------------------------
// Synchronously constructible
// ---------------------------------------------------------------------------

final Provider<SecureStorageService> secureStorageServiceProvider =
    Provider<SecureStorageService>(
      (Ref ref) => SecureStorageService(),
      name: 'secureStorageService',
    );

final Provider<PermissionService> permissionServiceProvider =
    Provider<PermissionService>(
      (Ref ref) => PermissionService(),
      name: 'permissionService',
    );

final Provider<ConnectivityService> connectivityServiceProvider =
    Provider<ConnectivityService>(
      (Ref ref) => ConnectivityService(),
      name: 'connectivityService',
    );

final Provider<BiometricService> biometricServiceProvider =
    Provider<BiometricService>(
      (Ref ref) => BiometricService(),
      name: 'biometricService',
    );

final Provider<ShareService> shareServiceProvider = Provider<ShareService>(
  (Ref ref) => ShareService(),
  name: 'shareService',
);

final Provider<HapticService> hapticServiceProvider = Provider<HapticService>(
  (Ref ref) => HapticService(),
  name: 'hapticService',
);

/// Local notifications for work that finishes while the user is elsewhere.
///
/// Constructed lazily rather than in bootstrap: the plugin is only initialised
/// on first use, so a user who never turns notifications on never pays for it
/// and the permission prompt never fires unasked.
final Provider<NotificationService> notificationServiceProvider =
    Provider<NotificationService>(
      (Ref ref) => NotificationService(),
      name: 'notificationService',
    );

final Provider<AppInfoService> appInfoServiceProvider =
    Provider<AppInfoService>(
      (Ref ref) => const AppInfoService(),
      name: 'appInfoService',
    );

// ---------------------------------------------------------------------------
// Derived
// ---------------------------------------------------------------------------

/// The running build's version, for the About row.
///
/// A `FutureProvider` rather than something resolved in bootstrap: it is read on
/// exactly one screen, and making the first frame wait on a platform channel to
/// populate a line of text nobody has scrolled to yet would be the wrong trade.
final FutureProvider<AppRelease> appReleaseProvider =
    FutureProvider<AppRelease>(
      (Ref ref) => ref.watch(appInfoServiceProvider).read(),
      name: 'appRelease',
    );

/// Live connectivity. Seeded with the current value so the first frame does not
/// flash an "offline" banner while the platform channel answers.
final StreamProvider<bool> connectivityProvider = StreamProvider<bool>((
  Ref ref,
) async* {
  final ConnectivityService service = ref.watch(connectivityServiceProvider);
  yield await service.isOnline;
  yield* service.onStatusChanged;
}, name: 'connectivity');

/// Convenience for widgets that only need a boolean and should assume online
/// until told otherwise — pessimism here would hide features unnecessarily.
final Provider<bool> isOnlineProvider = Provider<bool>(
  (Ref ref) => ref.watch(connectivityProvider).value ?? true,
  name: 'isOnline',
);
