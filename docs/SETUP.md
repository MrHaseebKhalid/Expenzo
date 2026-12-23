# Setup & Release Guide

Everything needed to build Expenzo and publish it on Google Play. The code,
Firebase project and CI are already set up; the steps marked **(owner)** need
the owner's own accounts or keys and can't be done from the repository.

## 1. Build and run

Requirements: Flutter **3.35.x** (stable) and Java 17.

```bash
flutter pub get
flutter run                  # on a connected phone or emulator
flutter analyze && flutter test
```

After changing a Hive model in `lib/models/adapters/`, regenerate its adapter:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Without Firebase (web, desktop, tests) the app runs with accounts stored on
the device and no cloud backup.

## 2. Firebase (already configured)

| Item | State |
| --- | --- |
| Project | `expenzo-app-b788e` (Spark, free plan) |
| Android app | `com.mrhaseebkhalid.expenzo`, config in `android/app/google-services.json` |
| Authentication | Email/Password enabled |
| Cloud Firestore | `(default)` database, rules from [`firestore.rules`](../firestore.rules) published |

`google-services.json` is meant to ship inside the app, so committing it is
normal. Access is protected by the Firestore rules, not by keeping the file
secret.

Recommended before launch **(owner)**:

1. **Restrict the Android API key.** Google Cloud console → APIs & Services →
   Credentials → "Android key (auto created by Firebase)" → Application
   restrictions: Android apps → add `com.mrhaseebkhalid.expenzo` with the
   SHA-1 of the upload key and of the Play app signing key (step 4).
2. **Add the same SHA-1 and SHA-256 fingerprints** to the Android app in
   Firebase → Project settings. Email/password sign-in works without them,
   but Google sign-in and App Check will need them later.
3. **Remove the old `com.example.expenzo` Android app** from Firebase →
   Project settings. The app no longer uses it.
4. If `firestore.rules` changes, publish it again in Firebase → Firestore →
   Rules (or `firebase deploy --only firestore:rules` with the Firebase CLI).

iOS builds aren't set up for release: there's no
`ios/Runner/GoogleService-Info.plist`, and the bundle id is still
`com.example.expenzo`.

## 3. Release signing (owner)

Google Play needs every release signed with the same **upload key**. If you
lose this key you can't update the app until Google resets it, so back up the
`.jks` file and its passwords somewhere safe (a password manager), not in git.

Create the key once:

```bash
keytool -genkey -v -keystore ~/expenzo-upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git-ignored):

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=upload
storeFile=/absolute/path/to/expenzo-upload-keystore.jks
```

`storeFile` may also be relative to `android/app/`. With this file present,
`flutter build appbundle --release` produces a Play-ready bundle at
`build/app/outputs/bundle/release/app-release.aab`. Without it, release builds
are signed with the debug key: fine for sideloading, rejected by Play.

### Signing in CI (optional)

To have GitHub Actions sign builds and also produce the `.aab`, add these
repository secrets (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | output of `base64 -w 0 expenzo-upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | key password |

Without the secrets, each CI build uses a new random debug key, so an APK
from one run can't be installed over an APK from another. Uninstall first.

Get the SHA-1 and SHA-256 fingerprints for step 2 with:

```bash
keytool -list -v -keystore ~/expenzo-upload-keystore.jks -alias upload
```

## 4. Versioning

The version is `version: <name>+<code>` in `pubspec.yaml` (currently
`1.0.0+1`). Play needs the code to go up with every upload, for example
`1.0.1+2`. Tagging a commit `v1.0.1` makes CI attach the APK to a GitHub
Release.

## 5. Publishing on Google Play (owner)

1. **Developer account**: create a Play Console account (one-time $25 fee).
2. **Create the app**: name "Expenzo", default language English, app, free.
3. **App content** (Policy → App content):
   - **Privacy policy**: Play needs a public URL. [`privacy-policy.md`](privacy-policy.md)
     is a draft to review and host, for example on mrhaseebkhalid.com.
   - **Account deletion**: the app deletes accounts in-app (Settings → Account
     settings → Delete Account). Play also needs a web page for deletion
     requests: [`delete-account.md`](delete-account.md) is a draft for that
     page.
   - **Data safety**: see the answers below.
   - Content rating questionnaire, target audience (18+ suits a finance
     app), ads: none.
4. **Store listing**: short and full description, 512×512 icon, 1024×500
   feature graphic, at least two phone screenshots.
5. **Testing**: personal developer accounts created after 13 Nov 2023 must run
   a **closed test with at least 12 testers, opted in for 14 days in a row**,
   before they can apply for production access.
6. Upload the signed `.aab` to the closed testing track, then production.

### Data safety answers

What the app stores, for the Data safety form:

| Data type (Play's name) | Collected | Why | Notes |
| --- | --- | --- | --- |
| Email address | Yes | Account management | Firebase Authentication |
| Name | Yes | Account management | Display name, optional |
| Other financial info | Yes | App functionality | Expenses, budgets and reminders the user enters; backed up to Firestore |
| App interactions | Yes | Analytics | Firebase Analytics |
| Crash logs, diagnostics | Yes | App functionality | Firebase Crashlytics |
| Device or other IDs | Yes | Analytics | Firebase installation ID |

- Data is encrypted in transit (HTTPS/TLS to Firebase).
- Users can delete their account and data in the app. The cloud backup is
  deleted first, then the account and the data on the device.
- No data is sold or shared with third parties beyond Google Firebase as a
  service provider.
- Permissions declared: notifications (reminders and budget alerts) and
  "run at startup" (to restore scheduled reminders after a reboot). No exact
  alarms, location, contacts or camera.
