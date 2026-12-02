# WholesaleMate

A wholesale customer ledger for Bangladeshi wholesalers, built with Flutter and
Firebase. **A product of Impact Sol.**

Wholesalers record sales and payments for their retail customers across one or
more stores, see who owes what, share statements and reminders, and run
reports, in English or Bangla. Anyone can sign up; an Impact Sol controller
approves every store before its books open.

| | |
| --- | --- |
| Version | 1.0.0 (build 1) — in preparation for Google Play ([readiness](docs/release/play-store-readiness.md)) |
| Android package | `com.impact_sol.wholesalemate` |
| Web | https://wholesalemate-24327.web.app |
| Backend | Firebase Spark plan: Auth, Firestore, Hosting, Crashlytics — no server ([why](docs/adr/0002-firebase-spark-plan-without-cloud-functions.md)) |
| Languages | English, Bangla |
| Contact | connect@impact-sol.com |

## Features

**Wholesaler**
- Several stores under one account; the same retailer can have a separate account at each store
- Sales and payments with safe corrections; dues and due ageing
- Credit limit per customer with a warning before a sale goes past it
- Promised payment dates, with today's collections on the dashboard and the dues list
- Amounts spelled out in words (English and Bangla, lakh and crore) while an entry is typed
- Reports with date filters, trends, store comparison and follow-up lists; share a period's summary as text
- Customer statements as PDF, text or WhatsApp; CSV export; receipts and SMS/WhatsApp reminders
- Built-in accounting calculator
- Works offline and says honestly whether a change has synced
- App lock, dark mode, Bangla

**Controller (Impact Sol)**
- Invite, activate, suspend and edit wholesalers; send password-reset emails
- Approve or reject store requests; suspend stores
- Service-wide figures

## How it fits together

```text
Flutter app (Android, web) ──► Firebase Auth
                           └─► Cloud Firestore ◄── firestore.rules  (all authorisation lives here)
GitHub Actions ──► Firebase Hosting (web app + privacy/deletion pages)
```

```text
Khan Trade                    a wholesaler account     businesses/{uid}
 ├── Khan Glass               a store, its own books   stores/{id}
 └── Khan Musical
Bondon Store                  one customer identity    customers/{id}
 ├── account at Khan Glass    due ৳20,000              storeCustomers/{storeId}_{customerId}
 └── account at Khan Musical  due ৳8,000               + transactions (storeId on each)
```

Details: [architecture](docs/architecture/overview.md) ·
[data model](docs/architecture/data-model.md) ·
[security model](docs/security/security-model.md).

## Quick start

Requires Flutter 3.44.9 (stable). Full instructions, including Android and the
rules test suite: [development setup](docs/development/setup.md).

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Firestore rules tests (Node 22+, Java 21+):

```bash
npm ci --prefix tool/security-tests
npx firebase-tools@15.25.1 emulators:exec --config firebase.test.json \
  --only firestore --project demo-wholesalemate 'npm test --prefix tool/security-tests'
```

## Repository layout

```text
lib/          app source              test/      Dart tests
tool/         scripts + rules tests   web/       web host + public privacy pages
android/      Android host app        docs/      documentation
release-assets/  Play Store graphics and release notes
firestore.rules, firestore.indexes.json, firebase.json
```

More: [repository structure](docs/development/repository-structure.md).

## Documentation

Everything is indexed in **[docs/README.md](docs/README.md)**, including the
formal requirements, design, test, user and operations documents.

| | |
| --- | --- |
| Contributing | [CONTRIBUTING.md](CONTRIBUTING.md) |
| Release process | [docs/release/release-process.md](docs/release/release-process.md) |
| Running the service | [docs/operations/controller-administration.md](docs/operations/controller-administration.md) |
| Changes | [CHANGELOG.md](CHANGELOG.md) |
| Security reports | [SECURITY.md](SECURITY.md) |

## Licence

Proprietary. © 2026 Impact Sol. All rights reserved. Not for redistribution.
