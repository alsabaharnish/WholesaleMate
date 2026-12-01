# Release verification — 13 November 2026

> **Superseded on 23 November 2026.** The Android package changed to
> `com.impact_sol.wholesalemate` and the code changed after these artifacts were
> built. Do not upload them. Rebuild and repeat these checks as described in the
> [submission handoff](../release/play-store-submission.md#impact-sol-changes--23-november-2026).

This records local verification of WholesaleMate 1.0.0, build 1. It does not
record a Google Play upload or approval. The final bundle uses the locally
configured private upload key; private key files and passwords are excluded
from source control and from this report. Source preparation began on
12 November 2026; the release handoff completed on 13 November 2026. Build and
automated checks ran on 12 November; installed-app navigation checks concluded
on 13 November.

## Completed checks

| Check | Result |
| --- | --- |
| Flutter analysis | Passed with no issues |
| Flutter test suite | Final full suite passed: 125 tests |
| Firestore security regression suite | 13 tests passed against the isolated demo emulator |
| Dart formatting | 26 files checked; no formatting changes required |
| Release web build | Passed, including Wasm dry run |
| Public privacy/deletion pages | Included in web build; links and support contact checked |
| Signed Android App Bundle | Built successfully |
| AAB signature | `jarsigner` verified; signer `CN=WholesaleMate Upload` |
| AAB signed entry verification | All 200 non-`META-INF` entries verified through JDK `JarFile` |
| Bundle native packaging | Uncompressed libraries; `PAGE_ALIGNMENT_16K` |
| 64-bit ELF LOAD alignment | All six ARM64/x86_64 libraries have alignment of at least 16 KB |
| ELF RELRO check | No writable LOAD data shares the trailing protected 16 KB page |
| Signed ARM64 release APK | Built successfully; 20.4 MB |
| APK signature | APK Signature Scheme v2 verified; signer `CN=WholesaleMate Upload` |
| APK ZIP alignment | `zipalign -c -P 16 -v 4` passed |
| Packaged manifest | Target API 36, internet permission, `WholesaleMate` label, backup disabled, cleartext HTTP disabled |
| Packaged debuggable flag | `false`, confirmed with Android APK Analyzer |
| Installed release app | Signed APK installed and cold-launched on an Android 36.1 ARM64 emulator |
| Runtime navigation | Login validation, invitation form, back navigation, privacy and account deletion passed |
| Deletion-request copy | Correct support address and copy confirmation verified without sending a message |
| Store graphics | 512×512 icon; 1024×500 feature graphic stored as RGB PNG without alpha |
| Phone screenshots | Two genuine 1080×1920 RGB JPEG screenshots captured from the signed APK |

The six checked libraries are `libapp.so`, `libflutter.so`, and
`libdatastore_shared_counter.so` for both ARM64 and x86_64. RELRO verification
accounts for padding beyond the end of a LOAD segment, as used by the datastore
library. Static alignment checks are separate from testing on a 16 KB device.

`jarsigner` reported the upload certificate's self-signed trust chain, lack of a
timestamp, and a stream-layout warning because signature manifest metadata is
stored after content in the Gradle-produced ZIP. Random-access `JarFile`
verification checked the signatures and expected signer for every application
entry. Acceptance by Google Play remains a Console/internal-track check.

## Artifacts

- Bundle: `build/app/outputs/bundle/release/app-release.aab`
- Bundle SHA-256: `8e50253f96d1f0561e75cb62449d49b46440aebca18b9c9aaa938808ef1eaf2b`
- ARM64 APK: `build/app/outputs/flutter-apk/app-release.apk`
- APK SHA-256: `8921b46f57d8c3b5aa11d8bcac401c95c120734dc66f3e7d7bd02cbb4b93a5a8`

The AAB is the Play submission format; the ARM64 APK is for local installation
checks.

## Installed-app checks

The final signed APK was installed on the existing `Medium_Phone_API_36.1`
ARM64 emulator using a disposable read-only overlay. The guest uses 4 KB pages.
The app cold-launched successfully, and the following paths were checked without
entering credentials or sending messages:

- Empty sign-in fields show their validation messages.
- The invitation form opens with usable fields and controls.
- The privacy policy opens and renders correctly.
- Account deletion is available while signed out, explains manual handling and
  displays `connect@impact-sol.com`.
- Copying a deletion request reports that the request was copied and still
  needs to be emailed. It does not claim that an account was deleted.
- Android back navigation returns to the previous screen.
- A second cold launch at 1080×1920 renders the sign-in form correctly.

Runtime evidence is in `docs/assets/runtime-screenshots/`. Clean phone screenshots in
`release-assets/phone-screenshots/` were captured from the actual signed APK and
converted to RGB JPEG without changing their visible content. No synthetic
customer records or mock app screens are included. The screenshots cover sign-in
and invitation; authenticated bookkeeping screenshots still need a test account.

The emulator initially lacked sufficient host disk space. Only reproducible
project build intermediates were cleaned; final outputs, mappings, native-symbol
outputs and existing AVD/user data were preserved. The safe retry succeeded.
The display override was reset and the temporary emulator was stopped when
verification completed.

## Remaining external checks

- Upload to a Play internal testing track, inspect Play's bundle validation and
  pre-launch report, and complete the account-specific review/testing steps.
- Exercise invited account signup, email delivery/verification, approval,
  authenticated multi-store bookkeeping, and offline/reconnection using isolated
  test accounts. No real customer ledger writes or outbound messages are part of
  the local unauthenticated smoke test.
- Test on a physical device and a 16 KB device/emulator. Static ELF and bundle
  alignment validation does not establish runtime behavior on 16 KB devices.
- Publish and verify the public privacy/deletion URLs, confirm support owns and
  monitors the inbox, complete Data safety and store declarations, and securely
  back up the private upload key and passwords.

See [Android release instructions](../release/android-release.md) and
[Google Play release checklist](../release/play-store-submission.md) for setup and submission
work.
