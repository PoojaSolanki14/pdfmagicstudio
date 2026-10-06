import 'package:flutter/foundation.dart';

import 'firebase_options.dart';

/// Build flavour. Selected at compile time via
/// `--dart-define=FLAVOR=staging`, defaulting to production.
enum AppFlavor { development, staging, production }

/// Compile-time configuration.
///
/// Nothing here is read from disk or the network, so it is safe to touch before
/// `runApp` and cheap enough to evaluate in a `const` context.
abstract final class AppConfig {
  static const String _flavorName = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'production',
  );

  static AppFlavor get flavor => switch (_flavorName) {
    'development' || 'dev' => AppFlavor.development,
    'staging' || 'stage' => AppFlavor.staging,
    _ => AppFlavor.production,
  };

  static bool get isProduction => flavor == AppFlavor.production;
  static bool get isDevelopment => flavor == AppFlavor.development;

  /// Analytics and Crashlytics are suppressed in debug builds and in the
  /// development flavour so local work never pollutes production dashboards.
  static bool get telemetryEnabled => kReleaseMode && !isDevelopment;

  /// Firebase App Check runs in debug-provider mode outside release builds.
  static bool get useAppCheckDebugProvider => !kReleaseMode;

  /// Base URL for the conversion backend added in Phase 8. Overridable per
  /// environment without a code change.
  static const String conversionApiBaseUrl = String.fromEnvironment(
    'CONVERSION_API_BASE_URL',
    defaultValue: 'https://api.pdfmagicstudio.com/v1',
  );

  /// Base URL for the AI gateway added in Phase 10.
  ///
  /// Separate from [conversionApiBaseUrl] because they are separate services
  /// with separate failure modes: one runs a document-format engine, the other
  /// holds a model API key. A build may reasonably have one and not the other,
  /// and collapsing them into a single define would make that inexpressible.
  static const String aiApiBaseUrl = String.fromEnvironment('AI_API_BASE_URL');

  // ---------------------------------------------------------------------------
  // Cloud (Phase 9)
  // ---------------------------------------------------------------------------

  /// Whether Google Drive browsing is available in this build.
  ///
  /// Not a `--dart-define`, because there is nothing meaningful to define. Drive
  /// is reached with the OAuth client that `google-services.json` and
  /// `GoogleService-Info.plist` already carry — the same credentials that make
  /// Google sign-in work — so the question "can this build talk to Drive" has
  /// exactly the same answer as "does this build have Firebase credentials".
  /// Making it a separate switch would let the two disagree, and the failure
  /// mode of that disagreement is a connect button that opens a chooser and then
  /// fails with a developer-error code.
  static const bool isGoogleDriveConfigured =
      DefaultFirebaseOptions.isConfigured;

  /// Whether library backup is available in this build.
  ///
  /// Backup is Firestore plus Cloud Storage, so it stands or falls with the same
  /// credentials. Being signed in with a durable account is a *second*,
  /// run-time condition, checked by `BackupRepository.isConfigured`.
  static const bool isCloudBackupConfigured =
      DefaultFirebaseOptions.isConfigured;

  /// OAuth client identifiers for the backends this app does not ship
  /// credentials for. Each needs its own app registration and redirect URI,
  /// which belong to whoever builds the app rather than to the source tree.
  static const String dropboxClientId = String.fromEnvironment(
    'DROPBOX_CLIENT_ID',
  );
  static const String oneDriveClientId = String.fromEnvironment(
    'ONEDRIVE_CLIENT_ID',
  );
  static const String boxClientId = String.fromEnvironment('BOX_CLIENT_ID');

  /// Base URL of a WebDAV server — Nextcloud, ownCloud, a NAS.
  static const String webDavBaseUrl = String.fromEnvironment('WEBDAV_BASE_URL');

  /// Largest single document a backup pass will upload.
  ///
  /// A ceiling rather than a quota: the point is that one 400 MB scan should not
  /// silently consume an account's whole allowance, and that a phone on a
  /// cellular connection should not spend twenty minutes on a file the user has
  /// forgotten about. Documents above it are reported as skipped, with the
  /// reason named, rather than dropped quietly.
  static const int backupMaxFileSizeBytes =
      int.fromEnvironment('BACKUP_MAX_FILE_MB', defaultValue: 100) *
      1024 *
      1024;

  /// Whether [url] is a base URL this build will send a document to.
  ///
  /// Both gateway URLs arrive as `--dart-define`s, which means the transport is
  /// chosen by whoever runs the build command — and an `http://` one taken from
  /// a local README works well enough that nothing surfaces it, while every page
  /// sent for conversion crosses the network in the clear. Android's network
  /// security config already refuses that at the platform level; refusing it
  /// here as well is what turns an unexplained connection error into the screen
  /// that says the service is not configured for this build.
  ///
  /// Plain HTTP is accepted outside release builds, and only there, because
  /// "the gateway is running on my laptop" is a real thing to be doing. Release
  /// takes no exceptions — not for localhost either, since nothing is listening
  /// on a user's phone.
  static bool isAcceptableGatewayUrl(String url) {
    final Uri? uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return false;
    return uri.scheme == 'https' || (!kReleaseMode && uri.scheme == 'http');
  }

  static String get bannerLabel => switch (flavor) {
    AppFlavor.development => 'DEV',
    AppFlavor.staging => 'STAGING',
    AppFlavor.production => '',
  };
}
