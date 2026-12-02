# Play Store readiness review — 23 November 2026

**Verdict: the code is release-quality, but the app cannot be uploaded yet.**
The remaining blockers are owner actions in Firebase and Play Console, listed
in order below. Nothing was uploaded, deployed or committed during this review.

## Blockers before the first upload

1. **Register the new package in Firebase and rebuild.** The package is now
   `com.impact_sol.wholesalemate`. The signed build fails until
   `android/app/google-services.json` matches it. Follow steps 1–4 in
   [the submission handoff](play-store-submission.md#impact-sol-changes--23-november-2026),
   then build:
   `flutter build appbundle --release --build-name=1.0.0 --build-number=1`.
   The previous bundle uses the old package and must not be uploaded.
2. **Publish the privacy and deletion pages.** On 23 November,
   `https://wholesalemate-24327.web.app/privacy.html` and `/delete-account.html`
   served the Flutter app shell, not the policy, because Hosting has not been
   deployed since the pages were added. Play rejects a non-working privacy
   link. Run `flutter build web --release` then
   `firebase deploy --only hosting`, and open both URLs signed out.
3. **Deploy the updated Firestore rules** with the release:
   `firebase deploy --only firestore:rules,firestore:indexes`. The app works
   with both old and new rules; the new ones close the gaps below.
4. **Confirm the controller login is a real mailbox.** A bare username signs in
   as `<username>@wholesalemate.app`. That domain had no DNS name servers when
   checked. If any controller uses a username, whoever registers the domain can
   receive its password-reset email and take over every tenant. Move
   controllers to an Impact Sol mailbox you control.
5. **Turn on Crashlytics in the Firebase console** (Crashlytics page for the
   new Android app). Release builds upload R8 mapping files during the build,
   so build with internet access. To check reporting, install the release
   build on a test device, run `adb shell am crash com.impact_sol.wholesalemate`,
   reopen the app, and confirm the crash appears in the console within minutes.
6. **Play Console content:**
   - App access: a dedicated, verified, activated reviewer wholesaler account
     with an approved store and synthetic data. Credentials go only in Play
     Console.
   - Screenshots: only sign-in and invitation exist. Add dashboard, customers,
     ledger and dues screenshots from the reviewer account (synthetic data only).
   - Data safety, content rating, target audience (adults; business tool),
     ads (none) and financial features (bookkeeping only, no money movement).
     Use the mapping in [the submission handoff](play-store-submission.md).
   - Back up `android/upload-keystore.jks` and `android/key.properties`
     together, somewhere safe outside this machine. Losing them blocks updates.
7. **Testing track.** Upload to internal testing first and read the pre-launch
   report. Organisation developer accounts are not subject to the
   12-tester/14-day closed-test rule for new personal accounts; confirm this on
   the Impact Sol account's dashboard.

## Fixed in this review

| Area | Problem | Fix |
| --- | --- | --- |
| Ledger accuracy | A customer owing one store and holding an advance at another showed as "Settled", and the inactive warning hid the due | Card and confirmation show due and advance separately |
| Ledger accuracy | "Collect" on Dues could post a payment to a store the customer did not owe, inventing an advance there | Collect only offers stores that hold the due; explains when that store cannot take entries |
| Ledger accuracy | The payment form could submit a preselected customer hidden from the picker | Preselect only customers the picker offers |
| Offline | Entries saved offline sorted as the oldest of their day and could drop out of Recent activity | Pending entries use a local write time and sort newest |
| Reliability | Saving a customer to 10+ stores exceeded the rules' 20-lookup limit and failed | Store links commit in batches of 8 |
| Security | Registration could create a profile without consuming the invite | Rules require the invite claim in the same batch |
| Security | Direct API writes could add entries for an inactive customer | Rules require an active customer for new entries and reassignment |
| UX | Raw Firebase/exception text in error messages | Plain-language messages; raw detail logged in debug builds only |
| UX | Bengali digits typed or pasted into amount/phone fields were silently dropped | Converted to 0–9 |
| UX | Amounts clipped at large text on small phones | Rows scale down instead of overflowing |
| Play policy | Privacy/deletion reachable only through an unlabelled shield icon | Labelled "Privacy policy" and "Delete account" links on sign-in and status screens, and in the account menu |
| Play policy | Privacy policy lacked children and policy-change sections | Added in app and web; a test keeps headings and date in sync |
| Build | `minSdk` followed Flutter's default | Pinned to 24 |
| Monitoring | Production crashes were invisible | Firebase Crashlytics in Android release builds; privacy policy and Data safety guidance updated (crash logs, diagnostics, installation IDs; 90-day retention) |

## Verification on 23 November 2026

- `flutter analyze`: no issues. `dart format`: no changes.
- `flutter test`: 184 passed (59 new since the review began).
- Firestore rules emulator suite: 16 passed (3 new), demo project only.
- Android build configuration (checked on the previous bundle, unchanged since):
  target/compile API 36, min API 24, R8 shrinking with mapping file, native
  debug symbols included, 16 KB page alignment, backups and cleartext traffic
  disabled, release signing enforced.
- Crashlytics (added after the review): an unsigned verification bundle for
  `com.impact_sol.wholesalemate` built from an isolated copy with AGP 9.0.1 and
  Crashlytics Gradle plugin 3.0.8. It contains the Crashlytics build ID, and
  no mapping file was uploaded. The web release build also compiles.
- The signed bundle was **not** rebuilt: blocked on blocker 1.

## Features added after the review (23 November 2026)

- Reports with date filters and a follow-up list; shareable customer
  statements (PDF, text, WhatsApp); CSV export; optional app lock;
  full Bangla interface with Bengali digits and lakh grouping.
- An unsigned release bundle with these features built from an isolated copy;
  every 64-bit native library, including the new `libdartjni.so`, has 16 KB
  LOAD alignment. New permissions are `USE_BIOMETRIC` and `USE_FINGERPRINT`
  (normal permissions, no Play declaration).
- **Before launch:** have a fluent Bangla reader go through the app in Bangla
  and the Bangla store listing. Translations were written to a shared glossary
  but have not been reviewed by a native speaker. Also test app lock and PDF
  sharing on a physical phone.

## Features added on 2 December 2026

- Credit limits, promised payment dates, amounts in words, a shareable report
  summary, and Rocket and Upay as payment methods. See the
  [changelog](../../CHANGELOG.md).
- **Blocker 3 is now a hard requirement.** The new account terms are two
  optional fields on `storeCustomers`. Rules deployed before this date refuse
  that one write (the app shows "not allowed"); everything else works with
  either rule set. Deploy `firestore:rules` before uploading a build made
  from this code.
- **Before launch:** include the new Bangla strings and the Bangla number
  words (`lib/amount_words.dart`) in the fluent reader's pass.
- Verified on 2 December: `flutter analyze` clean, `flutter test` green, and
  the rules emulator suite green (21 tests, 2 new).

## Recommended next (not blockers)

- **Firebase App Check** with Play Integrity and Firestore enforcement, to stop
  scripted clients from using up the Spark plan's shared daily quota. Register
  the Play app-signing SHA-256 before turning enforcement on.
- **Scale.** The controller dashboard and wholesaler ledgers load whole
  collections. Move controller totals to aggregate queries and paginate
  entries before tenants reach thousands of records, or move to Blaze with
  budget alerts.
- **Commit this work.** Over 40 files are uncommitted, and several Claude
  sessions edited this checkout at the same time. Review the combined diff and
  commit it on a branch before building the release you upload.
