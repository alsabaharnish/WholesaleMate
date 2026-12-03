# Changelog

All notable changes to WholesaleMate are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/) as described in
[release process](docs/release/release-process.md#versioning).

## [Unreleased]

### Added
- **Due ageing** on the Dues page (2026-12-03): the outstanding due split
  into 0–30, 31–60, 61–90 and over 90 days since each customer last paid
  (debts carried from the paper books with no date kept apart), as a bar
  and a row of bands. Tapping a band lists only those customers
  (`dueAgeBuckets` in `lib/reports.dart`).
- **Open sign-up** (2026-12-03). Anyone can choose **Create account**,
  verify their email and enter their business name, name and phone. The
  account opens at once with no store; customers and sales open when a
  controller approves the first store request. A waiting invitation for the
  email is still claimed, and invited accounts now also start active
  ([ADR 0012](docs/adr/0012-open-sign-up-with-store-approval.md)).
- **One pending store request at a time**, enforced by the rules through
  `storeRequestSlots/{uid}`. **Deploy the rules before shipping this client**:
  rules deployed earlier refuse uninvited sign-up and every new store request.
- **Credit limit** per customer at each store (2026-12-02). Set from the
  customer's ledger; the sale form warns when a sale would take the due past
  it and still lets it be saved; the dues list and ledger show how far over a
  customer is. Stored as `creditLimit` on the store-customer account.
- **Promised payment date** per customer at each store. The dashboard shows
  "Promised payments to collect" when a promised day has come, the dues list
  labels each promise ("today", "passed 4 days ago"), filters to those due by
  today and sorts by promised date. Stored as `promiseDate`.
- **Amount in words** under the amount field of the entry form and the credit
  limit, in English or Bangla with lakh and crore ("One lakh twenty-five
  thousand taka only", "এক লক্ষ পঁচিশ হাজার টাকা মাত্র"), so a slipped zero is
  seen before saving (`lib/amount_words.dart`).
- **Share summary** on the Reports page: the period's sales, collections by
  method, change in dues and total outstanding due as text for WhatsApp or
  any other app (`lib/report_summary.dart`).
- Rocket and Upay as payment methods, beside bKash and Nagad.
- Firestore rules and rules tests for the two new optional account fields.
  **Deploy the rules before shipping this client**: rules deployed earlier
  refuse the terms write (everything else keeps working).
- Engineering documentation set: architecture, data model, security model,
  privacy and data handling, development setup, coding standards, testing,
  localisation, release process, operations runbooks, ADRs, contribution and
  security policies, PR and issue templates (2026-12-01).
- Controller business figures computed through owner-scoped queries
  (`lib/business_figures.dart`) — in the working tree, not yet committed.
- Brand book under `docs/brand/`: foundations, the Impact Sol endorsement,
  logo kit, colour and type tokens, writing rules and component guidelines
  (2026-12-01).

### Changed
- **A livelier interface** (2026-12-03), still flat and on-brand. A Ledger
  Violet hero panel, ruled like a ledger page, carries the dashboard's due,
  the dues total and the controller's header. The dashboard adds quick-action
  tiles, a "Last 7 days" sales and collections chart and an all-time totals
  card, replacing the duplicated stat tiles. Sign-in, registration and
  account-state screens sit on a violet ledger band; the wide sign-in panel is
  violet. Customers are one line each on wide screens; the customer ledger
  shows one summary card; due cards label Call and Remind. The entries page is
  titled "Entries", as in the navigation. See
  [brand alignment](docs/brand/05-alignment-and-decisions.md).
- **Harmonised colours** (2026-12-03). Sales are a rose (#be123c) and
  payments a teal-green (#0f766e) instead of crimson and forest green: they
  sit with the violet and stay distinct for red-green colour blindness.
  Neutrals, the canvas and the navigation column take a slight violet tint in
  place of blue-grey and navy; the dark theme's surfaces follow, and its sale
  and payment tints are softer. The selected item in the navigation column is
  a quiet highlight with a violet marker. Every text pairing keeps 4.5:1 and
  every control edge 3:1 (`docs/brand/tokens.json`).
- `tool/screenshots/app_screenshots_test.dart` renders the main screens with
  sample data, in light and dark, phone and desktop, for design review
  without Firebase.
- Dependencies updated within their current major versions (2026-12-02):
  cloud_firestore 6.10.2, firebase_auth 6.7.1, firebase_core 4.15.2,
  firebase_crashlytics 5.4.1, url_launcher 6.3.3, local_auth_android 2.3.1.
  The next major Firebase line (core 5, firestore 7, auth 7, crashlytics 6)
  is left for after the first Play release.
- Brand alignment (2026-12-01): Inter bundled and set as the app, web page and
  feature-graphic typeface; eyebrows and status tags in sentence case; all
  gradients and ambient glows removed for flat surfaces; the dashboard headline
  is now a white card; stat badges, chart, avatar and error colours follow
  their brand tokens; outlined icons throughout; a visible focus ring on every
  button; reduced motion respected; spacing and radius tokens in `theme.dart`;
  copy uses "outstanding due", "Control centre" and "Sign-in email". See
  `docs/brand/05-alignment-and-decisions.md`.
- Documentation reorganised under `docs/`; obsolete setup and patch notes moved
  to `docs/archive/` (2026-12-01).
- Colour contrast: every text colour now keeps at least 4.5:1 on each ground it
  is used on, in both themes (2026-12-01). In the light theme, violet text and
  icons (`AppPalette.brand`) move from #6559E8 to #5648D8, sales from #D03B4C
  to #B5263A, payments from #13835F to #006D4E and pending from #8A5B00 to
  #845700; the dark `primaryContainer` moves from #352C86 to #30287C. Ledger
  Violet #6559E8 stays as `brandSolid` for the logo, primary buttons and the
  floating action button.
- Input fields rest with the new `AppPalette.outline` border (3:1 or more)
  instead of the hairline.
- `web/privacy.css` uses the app's ink, link and muted colours.
- In-app logo: the sign-in, splash and navigation marks now draw the ledger
  from the launcher icon (`BrandTile`, `LedgerGlyph` in `lib/widgets.dart`)
  on a flat Ledger Violet tile, replacing the Material storefront icon and
  the gradient (2026-12-01).
- The "A product of Impact Sol" credit sets the company name in Impact Sol
  Forest (#194538) on light grounds and Paper (#F7F6EF) on dark ones.

### Fixed
- Store performance amounts, "View all" links and other section actions sat
  in the middle of the card on wide screens instead of at the right edge.
- The dues list's Collect button lost the Inter typeface.
- Entry rows in a multi-store view cut the shop's name to a few letters on a
  phone; an entry without a description began with a stray "•".
- The business-details form said "This number is too long." about a long
  business or owner name.
- The calculator's "Copy result" copied more decimal places than the amount
  field accepts (1234.5 × 1.075 now copies 1327.09).
- The reports chart could overflow over a very long custom period.
- The promised-date picker's last day was computed in hours, not calendar
  days.
- The dashboard's outstanding due, its promised-payments card, the shared
  report summary and the controller's per-wholesaler figures left out debt on
  a store account that had been unticked for an active customer, so they
  showed less than the dues list. Such debt is still owed and now counts
  everywhere; only deactivated customers are left out.
- A customer who settled their account and bought on credit again is no
  longer listed for follow-up the next day: a debt's age is counted from when
  the current debt began, not from a payment that cleared an earlier one
  (2026-12-02).
- A customer's number written with another country's code (`+1 415…`) is no
  longer turned into a Bangladeshi number in WhatsApp and SMS links.
- Entry, customer and store-request forms on a phone held sideways with the
  keyboard up: the fields were squeezed to nothing between the header and the
  buttons. The header slims down and, with very little height, the buttons
  scroll with the form.
- The language and new-entry sheets scroll, so the last option is reachable
  on a short screen.
- App lock: the app locks when the phone's clock was moved back while it was
  in the background, instead of treating that as no time away.
- The Android unlock prompt's subtitle follows the app language.
- The invitation form hides its language and privacy buttons while the
  account is being created, so finishing cannot close the wrong screen.
- The controller's Try again shows loading instead of the old error.
- The store-request form's example name is translated.
- Editing an entry without changing its day no longer moves it a day on a
  device set to another time zone; an unchanged date is written back exactly
  (2026-12-01).
- At window widths of 720–800 dp (tablets in portrait, landscape phones) the
  Customers and Entries pages showed neither the header buttons nor the
  floating button, so customers could not be added there.
- Switching sections no longer selects every section passed on the way, and a
  section tapped mid-switch is the one shown.
- The Entries date filter reaches history older than 2020 and opens with a
  wrong clock, like the Reports and statement pickers.
- After verifying their email, a wholesaler's workspace opens with a fresh
  token instead of being refused by the rules; Resend on an already verified
  address says so instead of claiming an email was sent.
- Screens opened from the pending or verification screens (privacy, account
  deletion) close on sign-out instead of staying up for the next user.
- A phone number saved with Bangla digits passes the form check on edit.
- Customer search finds names and places written with Bangla digits, and a
  name with a number in it ("Road 5") no longer matches nearly every phone.
- `+880 01…` numbers drop the extra trunk 0, so WhatsApp and SMS links work.
- An unpaid opening balance stays on the follow-up list and keeps its due age
  when a new sale is recorded.
- Calculator history and expression line no longer show floating-point noise
  for amounts of ৳10 lakh and more (1,234,568.1 read 1,234,568.1000000001).

## [1.0.0] — build 1, in preparation (not yet on Google Play)

First Play Store release, published by Impact Sol as
`com.impact_sol.wholesalemate`. Release status and remaining owner actions:
[Play Store readiness](docs/release/play-store-readiness.md).

### Added
- Multi-store ledger: one wholesaler account owns several stores; one customer
  identity can hold separate accounts at each store.
- Store requests approved by a controller; store suspension (read-only).
- Invitation-only wholesaler onboarding with email verification and controller activation.
- Controller Control Center: invites, activation and suspension, profile edits,
  password-reset emails, store approval, service-wide figures.
- Sales and payments with correction history; dues and due ageing.
- Business reports with date filtering, trends, store tables and follow-up lists.
- Shareable customer statements (PDF, text, WhatsApp) and CSV export.
- Receipts and due reminders through WhatsApp or SMS.
- Accounting calculator.
- Bangla translation alongside English.
- Device app lock (biometrics or screen lock).
- Light, dark and system appearance.
- Offline-aware saving that reports whether a change has synced.
- Crashlytics crash reporting for Android release builds.
- Public privacy policy and account-deletion pages.
- Firestore rules regression suite run in CI against an isolated emulator.

### Changed
- Android package renamed from `com.alsabaharnish.wholesalemate` to
  `com.impact_sol.wholesalemate` before the first upload (2026-11-23).
- Firebase Spark plan only; Cloud Functions removed ([ADR-0002](docs/adr/0002-firebase-spark-plan-without-cloud-functions.md)).

### Security
- Rules enforce tenant isolation, immutable ownership and store of entries,
  two-decimal money limits, no client deletes, and invite-consuming registration.
  See [security model](docs/security/security-model.md).

## History before 1.0.0

Development started on 2026-08-01. Pre-release milestones, from Git history:

| Date | Milestone |
| --- | --- |
| 2026-08-01 | Initial Flutter + Firebase setup; Hosting workflow |
| 2026-08-02 | Free (Spark) multi-tenant controller system; Android support |
| 2026-08-15 | Multi-store model and migration tooling |
| 2026-08-24 | Read-only suspended/inactive ledgers; stream error recovery |
| 2026-11-23 | Play release preparation; reports; statements; app lock; Bangla |
| 2026-11-25 | Receipts, SMS reminders, due ageing, account settings |
| 2026-12-01 | Full review fixes (ledger, rules, auth, layout) |
