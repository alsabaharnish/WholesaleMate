# Development setup

Get from a fresh machine to a running app and a green test suite. If a step
here is wrong, fix this page in the same pull request.

## 1. Install tools

| Tool | Version | Used for |
| --- | --- | --- |
| Flutter (stable) | **3.44.9** (pinned in CI) | App, tests, analysis |
| Dart | Bundled with Flutter (SDK constraint `>=3.6.0 <4.0.0`) | |
| JDK | 17 for Android builds; 21 for the Firestore emulator | |
| Android SDK | Platform 36, Build-tools 36.0.0, NDK 28.2.13676358 | Android builds |
| Node.js | 22 or newer | Rules tests, maintenance scripts |
| Firebase CLI | 15.25.1 (CI uses `npx firebase-tools@15.25.1`) | Emulator, deploys |
| Python | 3.9+ | `tool/l10n_merge.py`, `tool/generate_android_firebase_config.py` |
| FlutterFire CLI | latest | Only when re-registering Firebase apps |

Check with `flutter doctor -v`.

## 2. Clone and fetch dependencies

```bash
git clone https://github.com/alsabaharnish/WholesaleMate.git
cd WholesaleMate
flutter pub get
npm ci --prefix tool/security-tests      # rules test suite
```

## 3. Firebase configuration

The app runs against the Firebase project in `lib/firebase_options.dart`
(`wholesalemate-24327`). That file and `.firebaserc` are committed: Firebase
client configuration is public; access is controlled by security rules.

For Android you also need `android/app/google-services.json` (ignored by Git).
Either download it from the Firebase console (Android app
`com.impact_sol.wholesalemate`) or generate it from the committed options:

```bash
python3 tool/generate_android_firebase_config.py
```

**Do not develop against production data.** Use your own test accounts, created
by a controller invitation, or run against the emulator for rules work. A
separate staging Firebase project is recommended (see the roadmap in
[CHANGELOG](../../CHANGELOG.md)); until it exists, treat every write you make as real.

## 4. Run the app

```bash
flutter run -d chrome          # web
flutter run -d <android-device> # Android (needs google-services.json)
```

To sign in you need an account:

- **Controller:** created by hand, see [controller administration](../operations/controller-administration.md).
- **Wholesaler:** choose **Create account** on the login screen, verify the email, enter the business details, then request a store and have a controller approve it. An invited email follows the same steps and skips the business details.

## 5. Verify everything is green

```bash
python3 tool/l10n_merge.py   # only if you touched lib/l10n/src
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Rules tests (needs Java 21):

```bash
npx firebase-tools@15.25.1 emulators:exec --config firebase.test.json \
  --only firestore --project demo-wholesalemate \
  'npm test --prefix tool/security-tests'
```

## 6. Release signing (maintainers only)

Release builds need the upload keystore. Copy `android/key.properties.example`
to `android/key.properties` and fill in the keystore path and passwords. Never
commit either file. Full steps: [Android release](../release/android-release.md).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Release signing is not configured` | Expected without `key.properties`. For a verification-only build: `ORG_GRADLE_PROJECT_allowUnsignedRelease=true flutter build appbundle --release`. |
| Android build fails on `google-services.json` package mismatch | The file must be for `com.impact_sol.wholesalemate`. Re-download or regenerate it. |
| `generate_android_firebase_config.py` refuses to run | It never overwrites an existing `google-services.json`; delete or move the old one first. |
| Missing translation getters after editing ARB files | Run `python3 tool/l10n_merge.py` (it also runs `flutter gen-l10n`). |
| Emulator port 8085 in use | Stop the other emulator; the port is fixed in `firebase.test.json`. |
| Signed in but stuck on "pending" | A controller must activate the business in the Control Center. |
