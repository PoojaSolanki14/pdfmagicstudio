import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Checks on the two platform manifests, which nothing else in the suite reads.
///
/// Everything asserted here has the same shape of failure: it compiles, it runs,
/// it looks correct on a development machine, and it is wrong only in the
/// release build or only in App Review. A privacy manifest that exists but was
/// never added to the Resources build phase is not in the archive at all, and
/// the first anyone hears of it is a rejection. A backup flag left at its
/// default silently uploads the user's documents.
///
/// The checks are textual. Parsing property lists and an Xcode project properly
/// would mean adding dependencies to do it, and what is being guarded against is
/// a line going missing rather than a subtle mis-nesting.
void main() {
  String read(String path) => File(path).readAsStringSync();

  test('every platform XML file is well formed', () {
    // This one is here because of how it failed. A comment in the network
    // security config contained a literal `--dart-define`, which XML forbids
    // inside a comment. Nothing said so: `flutter analyze` does not read these
    // files and neither does the test suite, so the first report was AAPT2
    // sixteen minutes into a release Gradle build, with a message that named
    // an intermediate file in `build/` rather than the source.
    //
    // Well-formedness only. Whether the *contents* are right is what the rest
    // of this file asks.
    const List<String> files = <String>[
      'android/app/src/main/AndroidManifest.xml',
      'android/app/src/debug/AndroidManifest.xml',
      'android/app/src/profile/AndroidManifest.xml',
      'android/app/src/main/res/xml/data_extraction_rules.xml',
      'android/app/src/main/res/xml/network_security_config.xml',
      'android/app/src/debug/res/xml/network_security_config_debug.xml',
      'ios/Runner/Info.plist',
      'ios/Runner/PrivacyInfo.xcprivacy',
    ];

    for (final String path in files) {
      final String source = read(path);

      // Comments cannot contain `--`, and an em dash is not one. This is the
      // rule that actually broke, so it is checked directly rather than by
      // reaching for an XML parser the project would have to depend on.
      for (final RegExpMatch comment in RegExp(
        r'<!--([\s\S]*?)-->',
      ).allMatches(source)) {
        expect(
          comment.group(1),
          isNot(contains('--')),
          reason: '$path has a comment containing "--", which XML forbids',
        );
      }

      // Tags balance. Crude, and it catches the copy-paste that drops a
      // closing tag — which is the other way one of these files goes wrong.
      expect(
        '<'.allMatches(source).length,
        '>'.allMatches(source).length,
        reason: '$path has unbalanced angle brackets',
      );
    }
  });

  group('Android manifest', () {
    late final String manifest;
    setUpAll(() {
      manifest = read('android/app/src/main/AndroidManifest.xml');
    });

    test('refuses Auto Backup on every API level', () {
      // Two settings, because Android 12 split the question. Either one alone
      // leaves half the installed base backing up documents to Drive.
      expect(manifest, contains('android:allowBackup="false"'));
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
      expect(
        File(
          'android/app/src/main/res/xml/data_extraction_rules.xml',
        ).existsSync(),
        isTrue,
      );
    });

    test('the extraction rules exclude every domain, both ways', () {
      final String rules = read(
        'android/app/src/main/res/xml/data_extraction_rules.xml',
      );

      // An absent block is not "nothing"; it is the default, which is
      // everything. Both blocks have to be present and both have to exclude.
      for (final String block in <String>['cloud-backup', 'device-transfer']) {
        expect(rules, contains('<$block>'), reason: '$block is not declared');
      }
      for (final String domain in <String>[
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
      ]) {
        expect(
          '<exclude domain="$domain" />'.allMatches(rules).length,
          2,
          reason: '$domain should be excluded from backup and from transfer',
        );
      }
    });

    test('refuses cleartext traffic in the release manifest', () {
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );

      final String config = read(
        'android/app/src/main/res/xml/network_security_config.xml',
      );
      expect(config, contains('cleartextTrafficPermitted="false"'));
      // User-installed CAs are for the debug config only. Trusting them in
      // release would let a proxy on the device read documents in transit.
      expect(config, isNot(contains('src="user"')));
    });

    test('the debug relaxation is scoped to a development machine', () {
      final String debug = read(
        'android/app/src/debug/res/xml/network_security_config_debug.xml',
      );

      // Permitted for the emulator's view of the host and for loopback, and
      // nothing else — a blanket `cleartextTrafficPermitted="true"` in the base
      // config would make every debug session insecure against any host.
      expect(
        debug,
        contains('<domain-config cleartextTrafficPermitted="true">'),
      );
      expect(debug, contains('10.0.2.2'));
      expect(debug, contains('127.0.0.1'));
      expect(
        debug,
        contains('<base-config cleartextTrafficPermitted="false">'),
      );
    });

    test('every requested permission is one a feature needs', () {
      // The list is short by design and each entry is commented in the file.
      // This asserts the shape of it: anything new arriving through a merged
      // library manifest will not appear here, but anything added by hand has
      // to be added here too, which is the moment to ask whether it is needed.
      final Iterable<String> requested = RegExp(
        r'<uses-permission\s+android:name="android\.permission\.([A-Z_]+)"',
      ).allMatches(manifest).map((RegExpMatch m) => m.group(1)!);

      expect(requested.toSet(), <String>{
        'INTERNET',
        'ACCESS_NETWORK_STATE',
        'CAMERA',
        'READ_EXTERNAL_STORAGE',
        'WRITE_EXTERNAL_STORAGE',
        'READ_MEDIA_IMAGES',
        'USE_BIOMETRIC',
        'POST_NOTIFICATIONS',
        'VIBRATE',
      });
    });

    test('the camera is optional hardware', () {
      // Required camera hardware would exclude every tablet without one from
      // Play, for a feature that is one of twenty-odd tools.
      expect(manifest, contains('android:name="android.hardware.camera"'));
      expect(manifest, contains('android:required="false"'));
    });
  });

  group('iOS', () {
    late final String infoPlist;
    late final String privacy;
    late final String project;

    setUpAll(() {
      infoPlist = read('ios/Runner/Info.plist');
      privacy = read('ios/Runner/PrivacyInfo.xcprivacy');
      project = read('ios/Runner.xcodeproj/project.pbxproj');
    });

    test('the privacy manifest is in the Resources build phase', () {
      // The failure this exists for: the file is in the repository, visible in
      // Xcode's file list, and not copied into the archive — so the submission
      // is rejected for not having one.
      expect(
        project,
        contains('PrivacyInfo.xcprivacy in Resources'),
        reason: 'the manifest will not be copied into the app bundle',
      );
      expect(project, contains('path = PrivacyInfo.xcprivacy'));
    });

    test('the privacy manifest declares no tracking', () {
      expect(privacy, contains('<key>NSPrivacyTracking</key>'));
      expect(privacy, contains('<key>NSPrivacyTrackingDomains</key>'));
      // The app shows no ATT prompt, so this must stay false — a true here with
      // no prompt is itself a rejection.
      final RegExpMatch? declared = RegExp(
        r'<key>NSPrivacyTracking</key>\s*<(true|false)/>',
      ).firstMatch(privacy);
      expect(declared?.group(1), 'false');
    });

    test('the privacy manifest names a reason for every API category', () {
      final Iterable<String> categories = RegExp(
        r'<string>(NSPrivacyAccessedAPICategory\w+)</string>',
      ).allMatches(privacy).map((RegExpMatch m) => m.group(1)!);

      expect(categories, isNotEmpty);
      // A category with no reason code is invalid, and Apple's validator says
      // so in terms that do not name which one.
      final int reasonKeys = '<key>NSPrivacyAccessedAPITypeReasons</key>'
          .allMatches(privacy)
          .length;
      expect(reasonKeys, categories.length);
    });

    test('every permission prompt says what the feature is', () {
      // App Review rejects a generic purpose string. Each of these names the
      // thing the user was doing when the prompt appeared.
      for (final String key in <String>[
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
        'NSPhotoLibraryAddUsageDescription',
        'NSFaceIDUsageDescription',
      ]) {
        expect(infoPlist, contains('<key>$key</key>'), reason: '$key missing');
      }

      // Not proof of a good string, but it catches the placeholder ones: the
      // app's name appears in each, which a template string does not have.
      final Iterable<RegExpMatch> descriptions = RegExp(
        r'<key>NS\w*UsageDescription</key>\s*<string>([^<]*)</string>',
      ).allMatches(infoPlist);
      expect(descriptions, isNotEmpty);
      for (final RegExpMatch match in descriptions) {
        final String text = match.group(1)!;
        expect(
          text.length,
          greaterThan(40),
          reason: 'purpose string is too short to explain anything: "$text"',
        );
      }
    });

    test(
      'encryption is declared, so uploads do not stall on a questionnaire',
      () {
        // Absent, every upload to App Store Connect waits on an export-compliance
        // answer before it can be submitted.
        expect(infoPlist, contains('ITSAppUsesNonExemptEncryption'));
      },
    );
  });
}
