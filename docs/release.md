# Releasing PDF Magic Studio

What has to be true before a build goes to a store, and where each of those
things is configured. Written as a checklist because the failures it guards
against are all of the same kind: the app builds, installs and runs, and is
wrong in a way that only a user or a reviewer sees.

---

## Versioning

One line in `pubspec.yaml` feeds both platforms:

```yaml
version: 1.0.0+1
#        ^^^^^ ^
#        name  build number
```

Android maps these to `versionName` and `versionCode`; iOS to
`CFBundleShortVersionString` and `CFBundleVersion`. Nothing else in the source
tree holds a version — the About row reads it back off the running binary
through `package_info_plus`, so it cannot disagree with what the store shows.

**The build number only ever goes up.** Both stores reject a build whose number
they have already seen, including one from a submission that was rejected or
cancelled. Bump it for every upload, not for every release.

The version name is for people. Use it for what changed:

| Change | Example |
| --- | --- |
| A fix | `1.0.0` → `1.0.1` |
| A tool, a setting, anything new to find | `1.0.1` → `1.1.0` |
| A change that invalidates what someone learned | `1.1.0` → `2.0.0` |

---

## Signing

### Android

Release signing is read from `android/key.properties`, which is git-ignored:

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

Without that file the release build falls back to the **debug** keystore. That
is deliberate — `flutter build apk --release` still produces something
installable for local testing on a fresh clone — and it means a release build
that succeeds is not proof that it was signed with the right key. Check the
output before uploading:

```bash
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

Play App Signing holds the app signing key; the keystore above is the *upload*
key. Losing the upload key is recoverable through Play support. Losing an app
signing key on a project not enrolled in Play App Signing is not.

### iOS

Signing is Xcode's, from the team's provisioning profiles. CI builds with
`--no-codesign`, which is enough to catch compilation and CocoaPods breakage and
is not a shippable artefact.

---

## Build-time configuration

Everything here is optional. A build that defines none of it says so on the
screens concerned rather than showing buttons that cannot work.

| Define | Effect |
| --- | --- |
| `FLAVOR` | `development`, `staging` or `production` (default). Non-production builds show a corner ribbon and suppress analytics |
| `CONVERSION_API_BASE_URL` | Lights up the four Office conversions |
| `AI_API_BASE_URL` | Lights up the five AI tools. No model API key goes in the app |
| `BACKUP_MAX_FILE_MB` | Per-file backup ceiling; defaults to 100 |
| `DROPBOX_CLIENT_ID`, `ONEDRIVE_CLIENT_ID`, `BOX_CLIENT_ID`, `WEBDAV_BASE_URL` | Credentials for backends the app does not implement yet |

**Both gateway URLs must be HTTPS.** A release build treats an `http://` URL as
though the service were not configured at all — see
`AppConfig.isAcceptableGatewayUrl`. Android's network security config refuses it
at the platform level as well. Plain HTTP is accepted only outside release
builds, so a gateway on a development machine can be worked against.

```bash
flutter build appbundle --release \
  --dart-define=CONVERSION_API_BASE_URL=https://api.example.com/v1 \
  --dart-define=AI_API_BASE_URL=https://ai.example.com/v1
```

Google Drive and cloud backup have no define: both ride on the credentials a
configured Firebase project already carries. See
[`firebase_setup.md`](firebase_setup.md).

---

## Icons

`icon.png` at the repository root is the single source. To change the app icon,
replace that file — square, at least 1024px, the logo on a white background —
and run:

```bash
python tool/generate_app_icons.py     # needs pillow and numpy
flutter test test/release/app_icons_test.dart
```

It writes 25 Android files and 15 iOS ones. What it does that a generic
resizer does not, and why:

- **Fills the corners.** iOS masks with its own superellipse, which is rounder
  than this artwork's corners, so shipping the source as-is leaves white slivers
  where the two curves disagree. The corners are filled with the artwork's own
  edge red instead, making the icon full bleed.
- **Insets the adaptive foreground to 68dp, not 72dp.** A launcher may mask an
  adaptive icon to a circle only 66dp across. At 72dp the ends of the wordmark
  fall outside it; 68dp is the largest size at which all of it survives.
- **Builds the adaptive background as a bitmap.** The artwork is darker at its
  corners than along its sides, so a flat colour leaves a visible arc where the
  foreground meets it.
- **Generates a separate notification icon.** Android draws the status-bar icon
  as a silhouette, so pointing it at the launcher icon puts a solid white
  rectangle in the status bar. `ic_notification` is a page glyph on
  transparency.

The Android set is quantised to 256 colours, which is invisible at 48dp and
takes it from 373 KB to 128 KB in every APK. The 1024px store artwork is left
untouched.

## Store configuration

### In-app products

The paywall reads prices from the store and formats none of them itself, so
these ids have to exist before a build with the paywall is reviewed. **Never
rename one after release** — an id is the only thing tying an existing
subscriber to what they bought.

| Id | Type |
| --- | --- |
| `pms_pro_monthly` | Subscription |
| `pms_pro_yearly` | Subscription |
| `pms_pro_lifetime` | Non-consumable |

A build whose store has none of them shows the paywall's unavailable state
rather than an empty list.

### Data safety and privacy

Both stores ask what the app collects. The answers are the same on each, and
they follow from what the code does rather than from what an app of this shape
usually does — every tool that can run on the device does.

| Data | Collected | Linked to identity | Used for tracking | Why |
| --- | --- | --- | --- | --- |
| Email address, name, user id | Optional | Yes | No | Only for an account the user creates. The app is fully usable as a guest |
| Files and documents | Optional | Yes | No | Cloud backup writes to the user's own account; the conversion service and AI gateway receive a document only when that tool is opened |
| Crash logs | Yes | No | No | Crashlytics, release builds only |
| App interactions | Yes | No | No | Analytics, release builds only |
| Photos, contacts, location, identifiers | No | — | — | Never read |

The iOS side of this is declared in `ios/Runner/PrivacyInfo.xcprivacy`, which
also lists the required-reason APIs the app calls and why.
`test/release/platform_manifests_test.dart` fails if that file stops being part
of the Resources build phase — a manifest that exists but is not copied into the
archive is a rejection with no local symptom.

### What a reviewer needs

- **A test account is not needed.** "Continue as guest" is on the sign-in
  screen with the same weight as the account options.
- **The conversion, AI and cloud features are the only ones that need a
  network.** If the build under review has no `AI_API_BASE_URL`, those screens
  say so; that is the intended state, not a broken feature.
- **The camera permission is for the document scanner**, and the app is fully
  usable on a device without a camera — `android.hardware.camera` is declared
  `required="false"`.

---

## Pre-flight

```bash
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --exclude-tags golden
flutter test --tags golden
```

Then install the artefact on a device and open it. That last step is manual, and
it is the only check that runs the real binary against a real platform — see
[There is no automated start-up test](#there-is-no-automated-start-up-test)
below for why it is not a test.

### Then

- [ ] Build number bumped past the last upload.
- [ ] `android/key.properties` present, and the certificate on the artefact is
      the upload key rather than the debug one.
- [ ] Gateway defines are HTTPS, and point at production rather than staging.
- [ ] `FLAVOR` unset or `production` — a ribbon in the corner of a store
      screenshot is the classic one.
- [ ] Release notes written against the version name, not the build number.
- [ ] Install the artefact on a device that has never had the app, and open it.
      A first run is the only run that exercises onboarding, the permission
      prompts and an empty library, and it is the run every reviewer sees.

### Rollout

Play's staged rollout at 20% for the first day is worth the wait: Crashlytics
needs real users to say anything, and a crash-free rate is not a number a test
suite can produce. Both stores let a release be halted; neither lets one be
un-shipped.

---

## There is no automated start-up test

There was meant to be one. `integration_test` is the package for it, the test
was written against `bootstrap`, and the whole thing was pulled back out
because adding the dependency breaks `flutter build appbundle --release`:

```
android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java:109:
  error: package dev.flutter.plugins.integration_test does not exist
```

`integration_test` is a dev dependency, so the Flutter Gradle plugin keeps it
off the release variant's classpath — correctly, since a test harness has no
business in a shipped binary. The generated plugin registrant references it
anyway. The tool has the filter for this (`injectPlugins` drops dev-dependency
plugins when `releaseMode` is set) and on Flutter 3.44.8 the Android app-bundle
path does not apply it, so the registrant is regenerated with the reference on
every build, including after `flutter clean`.

Shipping outranks the test, so the dependency is gone. What replaces it is the
last line of the checklist above: install the artefact on a device that has
never had the app, and open it. That covers the same failures — a native library
missing from the bundle, an Isar schema that will not open on the device's file
system, a plugin whose registration throws — and it covers them by observation
rather than by assertion, which is worse and is not nothing.

To try it again on a later Flutter, add back:

```yaml
dev_dependencies:
  integration_test:
    sdk: flutter
```

and confirm `flutter build appbundle --release` still succeeds before writing
anything else.

## What is not automated

Said plainly, because a checklist that implies more coverage than exists is
worse than none.

- **Screenshots and store listings** are made by hand. Nothing verifies that the
  screenshots match the build.
- **The goldens are components, not screens.** They catch a colour, a weight or
  a wrapping change in the shared library. A screen that lays those components
  out wrongly is caught by its widget tests or by nothing.
- **In-app purchases are only really testable through a store.** The unit tests
  cover `Entitlement.blockFor` and the receipt mapping; a licence tester account
  on an internal track covers the rest.
- **Receipts are verified on-device**, so a rooted phone can defeat the check.
  What that unlocks is tools that already run locally — the capabilities that
  cost money per use are gated by their own backends.
