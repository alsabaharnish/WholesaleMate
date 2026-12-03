# WholesaleMate Google Play submission

Source prepared 12 November 2026; release handoff completed 13 November 2026.
This is not a record of Play approval. No Google Play upload/publication or
Firebase deployment was performed. Signed local artifacts and verification
results are recorded in [release verification](../archive/release-verification-2026-11-13.md).

## Release identity

- Name: WholesaleMate
- Publisher: Impact Sol. WholesaleMate is a product of Impact Sol and will be
  published from an Impact Sol organisation developer account, with the Play
  developer name `Impact Sol`
- Android package: `com.impact_sol.wholesalemate` (changed from
  `com.alsabaharnish.wholesalemate` on 23 November 2026, before any Play upload.
  Play never allows it to change after the first upload)
- Source version: `1.0.0+1` (first release, confirmed by the owner)
- Android target: API 36
- Audience: wholesale business operators; free sign-up, controller approval of each store
- Suggested category: Business
- Support contact in the current app and privacy pages: `connect@impact-sol.com`

The owner confirmed this is the first release and selected `connect@impact-sol.com` for support, privacy and deletion. Confirm that mailbox is monitored and the developer name matches the Play developer profile. A private upload key and signing settings were created locally, with owner-only file permissions, in `android/upload-keystore.jks` and `android/key.properties`. Both are ignored by Git. Back them up securely together before any Play upload. See [Android signing and build instructions](android-release.md).

## Impact Sol changes — 23 November 2026

The owner confirmed that WholesaleMate is an Impact Sol product and chose to:

- publish it from an Impact Sol organisation developer account;
- credit Impact Sol in the app ("A product of Impact Sol" on the sign-in screen,
  contacting `connect@impact-sol.com`) and in the in-app and public privacy and
  deletion pages, replacing the personal developer credit;
- change the Android package to `com.impact_sol.wholesalemate`. Package IDs
  cannot contain hyphens, so `impact-sol` is written as `impact_sol`.

**The signed bundle and APK listed in [release verification](../archive/release-verification-2026-11-13.md)
are superseded.** They use the old package and predate later code changes. Do
not upload them. Before rebuilding:

1. In the Firebase console for project `wholesalemate-24327`, add an Android app
   with package name `com.impact_sol.wholesalemate`.
2. Download its `google-services.json` and replace `android/app/google-services.json`.
   The build fails until this matches the new package.
3. Set the `android` `appId` in `lib/firebase_options.dart` to the new app's ID
   (`mobilesdk_app_id` in the new file).
4. Run `flutter analyze`, `flutter test` and
   `flutter build appbundle --release --build-name=1.0.0 --build-number=1`, then
   repeat the release verification checks on the new bundle.
5. After the new app works, the old `com.alsabaharnish.wholesalemate` Android app
   can be removed from Firebase.

The upload key does not depend on the package and stays the same.

## Store listing copy

**Title**

WholesaleMate

**Short description**

Manage wholesale customers, sales, payments and store-wise outstanding dues.

**Full description**

WholesaleMate helps wholesalers keep customer ledgers organised across their stores.

Record credit sales and customer payments, check outstanding dues, and review each customer's ledger history. Share one customer profile across stores while keeping every store's opening balances, sales, payments and dues separate.

Features include:

- Store-wise ledgers and a combined business dashboard.
- Customer profiles with contact details and notes.
- Sales and payment recording, with corrections to existing entries.
- Customer dues and advance balances.
- Reports: sales, collections, collection rate and store-wise totals for any period, plus a list of customers who need a follow-up.
- Customer statements you can share as a PDF, as text or straight to WhatsApp.
- CSV export of entries and customer balances.
- Bangla and English, chosen on each phone.
- Optional app lock with fingerprint, face or screen lock.
- Inactive customer records that preserve ledger history.
- A built-in accounting calculator.
- WhatsApp reminder drafts that you choose whether to send.
- Free sign-up; Impact Sol approves each store before its books open.

Sign up with your email, verify it, and request your first store; customers and sales open once WholesaleMate approves it. An internet connection is needed for sign-in and synchronisation. Pending changes are identified in the app when server confirmation is unavailable.

WholesaleMate records transactions for bookkeeping. Recording a payment does not transfer money or connect to a bank or mobile payment account.

## Bangla store listing (bn-BD)

Add Bangla as a listing language in Play Console and paste these. Keep the
English listing as the default.

**Title** — WholesaleMate

**Short description** (under 80 characters)

পাইকারি গ্রাহক, বিক্রি, জমা আর স্টোরভিত্তিক বাকির হিসাব এক অ্যাপে।

**Full description**

WholesaleMate দিয়ে হোলসেলাররা একাধিক স্টোরের গ্রাহকের খাতা গুছিয়ে রাখতে পারেন।

বাকিতে বিক্রি ও গ্রাহকের জমা লিখে রাখুন, বাকি দেখুন এবং প্রতিটি গ্রাহকের খাতার ইতিহাস দেখুন। একজন গ্রাহককে একাধিক স্টোরে যুক্ত করুন, তবে প্রতিটি স্টোরের আগের বাকি, বিক্রি, জমা ও বাকি আলাদা থাকবে।

সুবিধাসমূহ:

- স্টোরভিত্তিক খাতা এবং পুরো ব্যবসার ড্যাশবোর্ড।
- যোগাযোগের তথ্য ও নোটসহ গ্রাহকের প্রোফাইল।
- বিক্রি ও জমা লেখা, এবং আগের লেনদেন সংশোধন।
- গ্রাহকের বাকি ও অগ্রিম।
- রিপোর্ট: যেকোনো সময়ের বিক্রি, আদায়, আদায়ের হার ও স্টোরভিত্তিক হিসাব, আর যাদের তাগাদা দরকার তাদের তালিকা।
- গ্রাহকের হিসাব বিবরণী PDF, টেক্সট বা সরাসরি WhatsApp-এ পাঠানো।
- লেনদেন ও গ্রাহকের বাকির CSV এক্সপোর্ট।
- বাংলা ও ইংরেজি, প্রতিটি ফোনে আলাদাভাবে বাছাই করা যায়।
- আঙুলের ছাপ, মুখ বা স্ক্রিন লক দিয়ে ঐচ্ছিক অ্যাপ লক।
- নিষ্ক্রিয় গ্রাহকের খাতার ইতিহাস সংরক্ষিত থাকে।
- বিল্ট-ইন হিসাবের ক্যালকুলেটর।
- WhatsApp তাগাদার খসড়া — পাঠাবেন কি না আপনি ঠিক করবেন।
- কন্ট্রোলারের মাধ্যমে আমন্ত্রণ, অ্যাকাউন্ট অনুমোদন ও স্টোরের অনুরোধ।

ব্যবহারের জন্য আপনার WholesaleMate কন্ট্রোলারের আমন্ত্রণ, ইমেইল যাচাই এবং অ্যাকাউন্ট চালু হওয়া প্রয়োজন। সাইন ইন ও সিঙ্ক করতে ইন্টারনেট সংযোগ লাগে।

WholesaleMate শুধু হিসাব রাখার জন্য লেনদেন লিখে রাখে। জমা লিখলে কোনো টাকা পাঠানো হয় না এবং কোনো ব্যাংক বা মোবাইল পেমেন্ট অ্যাকাউন্টের সঙ্গে সংযোগ হয় না।

Have a fluent Bangla reader check this copy, and the in-app Bangla, before
publishing.

## Privacy and account deletion

The app includes a privacy policy and deletion-request path before and after sign-in. Deletion requests open an email draft; users must send it. If no email app is available, they can copy the request. Account deletion is handled manually by the operator; it is not an automatic purge.

Public source pages are `web/privacy.html` and `web/delete-account.html`. A Flutter web build includes them. Once the owner approves the disclosed practices and publishes Hosting, the expected URLs for the configured project are:

- `https://wholesalemate-24327.web.app/privacy.html`
- `https://wholesalemate-24327.web.app/delete-account.html`

These URLs must be deployed and checked publicly without sign-in before being entered in Play Console. Source files alone do not make the URLs live. Confirm the actual retention obligations and periods before publication; the draft currently explains active-account retention and individually disclosed legal exceptions. Keep in-app and website text consistent if the operator changes these practices.

Use [the deletion operations procedure](../operations/account-deletion.md) to fulfil requests. Do not mark requests complete after only suspending an account or deleting its Firebase Auth login.

## Data safety preparation

This mapping is based on the checked-in app code; the owner must confirm actual Firebase configuration and operational practices before submitting the form.

| Data | App usage | Required/optional context |
| --- | --- | --- |
| Email and user ID | Authentication, invitations, account access | Required for sign-in |
| Names and phone numbers | Business, store and customer profiles | Required for relevant records |
| Addresses | Store/customer location text; no GPS permission | Required customer address; some store fields optional |
| National ID / other personal information | Optional customer NID text | Optional; avoid unnecessary identity data |
| Payment contact numbers | Optional bKash and WhatsApp contact fields | Optional; no payment processing |
| Financial/purchase information | Opening balances, sales, payments and dues | Core bookkeeping data |
| Other user content | Business/customer/transaction notes | User-entered; some descriptions required |
| Firebase service data | Auth security IP addresses, app ID, SDK/platform metadata | Review Firebase's SDK disclosures |
| App info and performance: Crash logs | Firebase Crashlytics stack traces and error descriptions (Android release builds) | Collected automatically; purpose **Analytics** (diagnose and fix crashes); not shared |
| App info and performance: Diagnostics | Crashlytics/Sessions device model, OS version, app version, app state and session timing at crash time | Collected automatically; purpose **Analytics**; not shared |
| Device or other IDs | Crashlytics installation UUID and Firebase installation ID, used to count affected installations | Collected automatically; purpose **Analytics**; not linked to the account |

Declare data collection; do not answer that no data is collected. Account data and financial/customer records are sent to Firebase. Consider SDK service data as well as app fields. Firebase acts as a service provider; determine the form's sharing exceptions using Google's definitions. WhatsApp, email, statement sharing (PDF or text) and CSV export are explicit user-initiated sharing paths through the Android share sheet; Play does not count user-initiated transfers as sharing. App lock uses the Android biometric prompt: the app receives only success or failure, so no biometric data is collected. No advertising or Google Analytics SDK is declared in `pubspec.yaml`. Firebase Crashlytics (added 23 November 2026) collects the crash data above in Android release builds only, with no user identifier, custom keys or logs; Firebase keeps it for 90 days and encrypts it in transit. Users cannot opt out in the app, so answer that this collection is required. Verify the final artifact before submitting. Do not infer end-to-end encryption from encryption in transit.

## Play Console items still requiring owner action

- Create the Impact Sol organisation developer account. It needs a D-U-N-S
  number for Impact Sol (free from Dun & Bradstreet; allow up to 30 days), a
  Google payments profile whose legal name and address match the D-U-N-S record,
  official organisation documents, the organisation website, and a developer
  email and phone number that Play shows publicly. Set the developer name to
  `Impact Sol` so it matches the privacy policy and deletion page.
- Securely back up the locally generated upload signing key and signing settings, and enroll in Play App Signing on the first upload.
- Confirm privacy/retention practices and mailbox monitoring; publish and verify both public URLs. The owner has confirmed the support address.
- Complete Data safety, content rating, audience, ads and financial features declarations using actual behavior. This is business bookkeeping, with no loans, investing or money transfer in the current app.
- Provide a dedicated, verified, activated reviewer wholesaler account with a usable approved store and synthetic records. Put credentials and access instructions in Play Console's restricted App access area, not this repository. If controller functionality needs review, provide a separate restricted test setup; never expose a production controller login publicly.
- Upload the prepared `release-assets/play-store-icon.png` (512×512) and `release-assets/play-feature-graphic.png` (1024×500 RGB PNG, no alpha). Editable SVG sources accompany them. Two actual signed-app phone screenshots (1080×1920 RGB JPEG) are in `release-assets/phone-screenshots/`, covering sign-in and invitation. Add dashboard, customers, ledger and transaction screenshots using an activated test account and synthetic data. Do not expose real customer names, balances, phone numbers or NIDs.
- Run Play internal testing and the pre-launch report. Test a physical Android phone, account invitation/verification, sale/payment/edit, store switching, suspension, offline pending-write recovery, WhatsApp/email fallback, large text, dark mode and account-deletion request handling.
- The closed test with at least 12 opted-in testers for 14 days applies to new personal accounts, so it is not expected for the Impact Sol organisation account. Check the account's current Play Console requirements.

## Sources checked

- [Required information to create a Play Console developer account](https://support.google.com/googleplay/android-developer/answer/13628312): organisation accounts and D-U-N-S numbers (checked 23 November 2026).
- [Target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878): API 36 for new submissions/updates from 31 August 2026.
- [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311): privacy, retention and account deletion.
- [Account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111): in-app and external request paths, including support-email routes.
- [Firebase Android data disclosures](https://firebase.google.com/docs/android/play-data-disclosure): Auth and Firestore SDK service data.
- [Financial features declaration](https://support.google.com/googleplay/android-developer/answer/13849271).
- [Testing requirements for personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465).
- [Store preview asset requirements](https://support.google.com/googleplay/android-developer/answer/9866151): phone screenshots and feature graphic formats.

Requirements can change. Recheck these sources on submission day.
