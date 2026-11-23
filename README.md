# WholesaleMate Free Multi-Tenant Controller

WholesaleMate is a Flutter and Firebase wholesale ledger with two separated roles:

- **System controller**: operates the software service, invites wholesalers, edits profiles, approves or suspends access, approves new stores, monitors usage and sends password-reset emails.
- **Wholesaler**: runs one or more stores under a single account, managing each
  store's retailer customers, editable sales and payments, ledgers, dues,
  inactive customer records and an in-app accounting calculator.

For Google Play preparation, see [Android release builds](docs/ANDROID_RELEASE.md),
the [submission handoff](docs/PLAY_STORE_SUBMISSION.md) and the
[readiness review](docs/PLAY_STORE_READINESS.md), which lists the remaining
blockers. Production submission
requires a private upload signing key, live privacy/deletion URLs, accurate Play
declarations and device testing. Unsigned verification bundles cannot be uploaded.

## Multi-store model

A wholesaler account is an umbrella that owns one or more stores:

```text
Khan Trade                    the wholesaler account (businesses/{uid})
 ├── Khan Glass               a store, with its own books
 ├── Khan Cosmetics
 └── Khan Musical
```

A retailer such as Bondon Store is **one** customer profile — name, owner,
phone, address, NID — that can be assigned to several stores. Everything
financial stays separate per store: opening balance, current due, sales,
payments, transactions, ledger and store-specific notes. Bondon Store can owe
Khan Glass ৳20,000 and Khan Musical ৳8,000, and those figures never mix.

The store switcher moves between **All stores** (a combined dashboard with
store-wise performance) and any single store.

### Opening a new store

A wholesaler cannot open a store themselves. They submit a request from the
store switcher; the controller reviews the details and approves or rejects it,
optionally with a reason. Only approval creates the store, and Firestore rules
allow nobody but a controller to create one.

A controller can also suspend an individual store. A suspended store stays
**readable** — the wholesaler still needs to see who owes it money — but accepts
no writes, and is excluded from combined totals.

This edition is designed for the Firebase **Spark plan** and does not use Cloud Functions.

## Free-plan controller workflow

1. The controller creates an invitation with business name, owner name, login email and phone.
2. The wholesaler opens the public app and selects **Complete wholesaler invitation**.
3. The wholesaler creates their own password using the exact invited email.
4. Firebase sends a verification link to that inbox; the wholesaler must verify it before the invitation can be claimed.
5. The account starts as `pending`.
6. The controller activates the account from the control center.
7. The controller can later edit the business profile, suspend/reactivate access, monitor business totals and send a Firebase password-reset email.

The controller cannot directly choose another user's password on the Spark plan. Password changes use Firebase's secure email reset flow.

## Local validation

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

## Deploy free services

```bash
firebase use wholesalemate-24327
firebase deploy --only firestore:rules,firestore:indexes
flutter build web --release
firebase deploy --only hosting
```

## Main collections

```text
users
businesses                            the wholesaler umbrella
wholesalerInvites
stores                                one document per store
storeRequests                         applications awaiting approval
customers                             shared identity, holds no money
storeCustomers/{storeId}_{customerId} the per-store account and balance
transactions                          + storeId
```

`ownerId` identifies the owning wholesaler on every document, and `storeId`
identifies the store whose books an entry belongs to. A `storeCustomers`
document id is derived from its own `storeId` and `customerId`, so a customer
cannot be linked to one store twice and membership is a single existence check.

Owner, store and creation time are immutable after a write: an entry can be
corrected but never moved to another store's books. Deletes are disabled on
financial records — removing a customer from a store deactivates the link and
keeps its history. Firestore rules enforce tenant isolation, per-store
scoping and controller-only administration.

## Migrating an existing single-store database

`tool/migrate_multistore.js` converts the old shape. Order matters and is
documented in the script header — briefly: run the additive migration, deploy
the rules, deploy the app, then strip the legacy `openingBalance`. Use
`tool/verify_migration.js` (`npm run verify`) to confirm no balance moved.

Read `FREE_SPARK_SETUP.md` for the exact setup order.
