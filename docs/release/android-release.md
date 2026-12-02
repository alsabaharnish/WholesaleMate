# Android release

The application ID is `com.impact_sol.wholesalemate` (changed from
`com.alsabaharnish.wholesalemate` on 23 November 2026, before the first Play
upload). Play never allows it to change after the first upload, so keep it for
every update to the listing. Android builds target and compile API 36;
the installed Flutter SDK uses NDK 28.2.13676358. The main manifest grants
internet access for Firebase, blocks cleartext HTTP, and excludes local
authentication and ledger caches from Android backup/device transfer.

## Configure the build

1. Install a compatible Flutter stable SDK, JDK 17 or newer supported by Gradle,
   Android SDK Platform 36, and the NDK version selected by Flutter.
2. Run `flutter pub get`.
3. Provide `android/app/google-services.json` downloaded from the Firebase Android
   app matching the application ID above and the project in
   `lib/firebase_options.dart`. The file is intentionally ignored by Git.
   Clean CI checkouts can run `python3 tool/generate_android_firebase_config.py`
   to reconstruct the matching public client configuration from the checked-in
   options. This script refuses to overwrite an existing file.
4. Use the app owner's upload keystore. For an existing Play app, use its
   registered upload key. For a first release, the owner must create and securely
   back up an upload key and enroll in Play App Signing. A private upload key
   and signing properties have now been created locally for the first release;
   back them up securely outside source control. Build scripts do not create or
   replace keys, and do not use the Android debug key for release builds.
5. On a clean machine without signing settings, copy
   `android/key.properties.example` to `android/key.properties` and enter the
   real keystore path, passwords and alias. Do not overwrite the existing
   configured file in this workspace. Paths are absolute or relative to
   `android/`. Both private signing properties and keystores are ignored by Git.

## Validate and build

```sh
flutter analyze
flutter test
flutter build appbundle --release --build-name=1.0.0 --build-number=1
```

Use an unused, increasing build number for every Play upload. The output is
`build/app/outputs/bundle/release/app-release.aab`. A normal release build fails
with an actionable error if signing is missing. Store signing material in
private CI secrets when building outside the owner's machine.

For **build verification only** on a clean machine without signing settings,
the following opt-in permits an unsigned release without the owner's private key:

```sh
ORG_GRADLE_PROJECT_allowUnsignedRelease=true flutter build appbundle --release
```

An unsigned bundle is not a submission artifact and cannot be uploaded to Play.
When valid signing settings already exist, this override does not disable
signing. Rebuild without the override after configuring the real upload key.

The Android checks workflow pins Flutter 3.44.9, runs analysis and tests, and
compiles this unsigned bundle on pull requests and pushes to `main`. Its saved
artifact is explicitly for verification. The existing Firebase Hosting workflows
also pin Flutter and validate/build the web app before their existing deployment
steps. No workflow signs or publishes Android releases.

The Firestore rules workflow runs the backend security regression suite against
an isolated `demo-wholesalemate` emulator, with no live Firebase credentials.

## Verify before submission

- Inspect the final bundle in Android Studio's APK Analyzer or Play Console:
  package, version, target API, signing certificate, permissions, and native
  libraries. Confirm the release is not debuggable.
- Verify 16 KB ELF and bundle alignment for the final artifact, including every
  native dependency; test on a 16 KB emulator/device. Modern AGP and NDK defaults
  help, but they do not prove that every bundled native library is compatible.
  `bundletool dump config --bundle=app-release.aab` should report
  `PAGE_ALIGNMENT_16K`. Follow the official instructions for ELF and APK checks.
- Install through a Play internal testing track and run the pre-launch report.
  Test sign-up (with and without an invitation), email verification, login/reset, store switching,
  customer creation/edit, sales, payments, ledger corrections, suspension,
  offline/reconnect behavior, sign-out and deletion requests. Use isolated test
  accounts and data.
- Test a compact phone, a tablet, large text, dark mode, Android back navigation,
  rotation, and process restart. Review screenshots for clipped content.
- Complete the store listing, support contact, privacy/deletion URLs, Data safety,
  content rating, target audience, app access instructions and reviewer credentials.
  Reviewers can sign up, but the ledger opens only with an approved store, so
  give them a reviewer account that has one. Account-specific
  verification or closed-testing requirements must be completed in Play Console.
- Check the release readiness documentation for backend and privacy requirements.

The signed artifacts and completed local checks are recorded in
[release verification](../archive/release-verification-2026-11-13.md), completed 13 November 2026
from source prepared on 12 November. The checklist also includes external
device and Play Console checks that remain to be completed before submission.

## Official requirements checked on 12 November 2026

- New phone/tablet apps and updates must target API 36 under the current
  [Google Play target API policy](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en).
- Apps targeting API 35+ must support 16 KB pages. The current
  [Android page-size guidance](https://developer.android.com/guide/practices/page-sizes)
  lists the compatibility checks and a 1 February 2027 update enforcement date.
- See [Flutter's Android deployment guide](https://docs.flutter.dev/deployment/android)
  for upload-key and app-bundle setup.
