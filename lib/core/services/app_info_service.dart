import 'package:package_info_plus/package_info_plus.dart';

/// What the running build calls itself.
///
/// Read from the platform rather than from a constant in Dart. The store shows
/// the version the *binary* declares, and a hand-maintained constant drifts from
/// it the first time someone bumps `pubspec.yaml` and forgets — which turns
/// every support conversation that starts "which version are you on?" into a
/// wrong answer.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.build,
    required this.packageId,
  });

  /// The user-facing version — `1.0.0`. `CFBundleShortVersionString` on iOS,
  /// `versionName` on Android.
  final String version;

  /// The build number the store increments — `versionCode` / `CFBundleVersion`.
  /// Two builds can share a version and never share this.
  final String build;

  /// The application id, which differs from the iOS bundle id in debug builds
  /// (`.debug` suffix) and is what a Play Console report will quote.
  final String packageId;

  /// What the About row shows: `1.0.0 (14)`.
  ///
  /// Both parts, always. The version alone cannot identify which of a week's
  /// builds a crash came from, and the build number alone means nothing to the
  /// person reading it out.
  String get label => '$version ($build)';
}

/// Reads the running build's identity.
class AppInfoService {
  const AppInfoService();

  Future<AppRelease> read() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return AppRelease(
      version: info.version,
      build: info.buildNumber,
      packageId: info.packageName,
    );
  }
}
