# Firebase setup

The app runs without Firebase — auth falls back to a local guest session and
telemetry is disabled. Follow this when you want accounts, sync and crash
reporting.

## 1. Generate the configuration

```bash
dart pub global activate flutterfire_cli

flutterfire configure \
  --project=<your-firebase-project-id> \
  --platforms=android,ios \
  --android-package-name=com.pdfmagicstudio.pdf_magic_studio \
  --ios-bundle-id=com.pdfmagicstudio.pdfMagicStudio \
  --out=lib/core/config/firebase_options.dart
```

This overwrites the placeholder `firebase_options.dart` (whose
`isConfigured` is `false`, which is what keeps a fresh clone runnable) and drops:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

Once `google-services.json` exists, `android/app/build.gradle.kts` applies the
Google Services and Crashlytics Gradle plugins automatically — the `if
(file(...).exists())` block at the bottom of that file.

> **Note.** The generated `firebase_options.dart` will not declare
> `isConfigured`. Add `static const bool isConfigured = true;` to the generated
> class, or `bootstrap()` will keep skipping initialisation. Re-add it after every
> regeneration.

## 2. Add the debug build's application ID

Debug builds use `applicationIdSuffix = ".debug"`, so register a **second**
Android app in the Firebase console with package name
`com.pdfmagicstudio.pdf_magic_studio.debug`, then re-download
`google-services.json`. Without this, debug builds fail App Check and cannot
sign in.

## 3. Enable the sign-in providers

Firebase console → Authentication → Sign-in method:

| Provider | Extra steps |
| --- | --- |
| Anonymous | none |
| Email/password | none |
| Google | Add your debug and release SHA-1 **and** SHA-256 fingerprints under Project settings → Your apps → Android |
| Apple | Requires a paid Apple Developer account; configure Sign in with Apple in the Apple Developer portal and paste the Services ID, Team ID and key into Firebase |

Get the Android fingerprints with:

```bash
cd android && ./gradlew signingReport
```

## 4. iOS URL scheme

Open `ios/Runner/GoogleService-Info.plist`, copy the `REVERSED_CLIENT_ID`
value, and add it to `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.YOUR-REVERSED-CLIENT-ID</string>
    </array>
  </dict>
</array>
```

Google sign-in on iOS silently fails to return without this.

## 5. App Check

Debug builds use the debug provider and print a token on first launch. Register
it at Firebase console → App Check → Apps → Manage debug tokens, otherwise
Firestore and Storage requests are rejected in development.

Release builds use Play Integrity (Android) and App Attest (iOS); both need to
be enabled in the console before shipping.

## 6. Google Drive access (Phase 9)

Drive import needs no extra credentials — it uses the OAuth client that
`google-services.json` and `GoogleService-Info.plist` already carry, which is why
`AppConfig.isGoogleDriveConfigured` is simply
`DefaultFirebaseOptions.isConfigured`. Two things do need doing in the *Google
Cloud* console for the project Firebase created, though, and neither is optional
before a public listing:

1. **Enable the Drive API.** APIs & Services → Library → Google Drive API. Until
   this is on, every listing returns a 403 whose message is about the API not
   being enabled for the project.
2. **Add the scope to the OAuth consent screen.** The app requests
   `https://www.googleapis.com/auth/drive.readonly`.

That second one has a cost worth knowing about before you commit to it.
`drive.readonly` is one of Google's **restricted** scopes: shipping it on a
public listing requires app verification, and above a certain install count an
annual third-party security assessment. The cheap alternative, `drive.file`, does
not need any of that — and is useless here, because it only ever sees files the
app itself created, which for an import browser is an empty folder. There is no
middle option; see `GoogleDriveClient.scope` for the same note at the call site.

While the app is unverified, Google caps it at 100 test users, added under
Audience → Test users. That is enough for development and not enough to ship.

## 7. Verify

```bash
flutter run
```

The log should show `Bootstrap complete (flavour: production, firebase: true)`.
If it reads `firebase: false`, the line above it explains why.

## Security rules

Firestore and Storage default to locked. Minimum viable rules for the sync
features added in Phase 9:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

Both scope every document and object to the owning uid. Anonymous sessions get a
uid too, which is why upgrading an anonymous account uses `linkWithCredential`
rather than a fresh sign-up — it preserves the uid and therefore the data.

The rules would happily let an anonymous session write, but backup refuses one:
`FirebaseBackupRepository.isConfigured` returns false unless the user is signed
in with a durable method. An anonymous uid is real but disposable — it does not
survive a reinstall or reach a second device — so backing up to it would promise
a restore that cannot happen, and the screen says so instead. The paths the rules
above protect are exactly the ones the repository writes:
`users/{uid}/backups/{contentHash}` in Firestore and
`users/{uid}/library/{contentHash}.pdf` in Storage.
