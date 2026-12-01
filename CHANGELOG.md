# Changelog

All notable changes to WholesaleMate are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/) as described in
[release process](docs/release/release-process.md#versioning).

## [Unreleased]

### Added
- Engineering documentation set: architecture, data model, security model,
  privacy and data handling, development setup, coding standards, testing,
  localisation, release process, operations runbooks, ADRs, contribution and
  security policies, PR and issue templates (2026-12-01).
- Controller business figures computed through owner-scoped queries
  (`lib/business_figures.dart`) — in the working tree, not yet committed.

### Changed
- Documentation reorganised under `docs/`; obsolete setup and patch notes moved
  to `docs/archive/` (2026-12-01).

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
