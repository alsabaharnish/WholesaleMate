# Privacy and data handling

| | |
| --- | --- |
| Public policy | `web/privacy.html` → `https://wholesalemate-24327.web.app/privacy.html` |
| Deletion page | `web/delete-account.html` → `/delete-account.html` |
| In-app | `lib/privacy_screen.dart` (Privacy, Account deletion) |
| Contact | `connect@impact-sol.com` |
| Last reviewed | 1 December 2026 |

This page is for engineers. It says what personal data the system holds, where,
and what you must keep in sync when you change it. The public policy is the
legal text; this page must never contradict it.

## Data inventory

| Data | Subject | Stored in | Notes |
| --- | --- | --- | --- |
| Sign-in email, password hash | Wholesaler, controller | Firebase Auth | Passwords never touch our code beyond the Auth SDK. |
| Name, email, business name, phone | Wholesaler | `users`, `businesses`, `wholesalerInvites` | |
| Store details | Wholesaler | `stores`, `storeRequests` | |
| Shop name, owner name, address, phone | Retail customer | `customers` | Entered by the wholesaler. |
| **National ID (NID)**, bKash and WhatsApp numbers | Retail customer | `customers` | Optional. Highest-sensitivity field; never log it, never put it in crash reports or analytics. |
| Sales, payments, balances, notes | Retail customer / wholesaler | `storeCustomers`, `transactions` | |
| Crash reports | Device | Firebase Crashlytics (Android release) | Error, stack trace, app version, device model only. No user ID or custom keys. |
| App-lock, language, theme settings | Device | `shared_preferences` on the device | Biometric data never reaches the app. |
| Firestore offline cache | Device | App storage | Excluded from Android backup and device transfer. |

Statements and reminders the wholesaler sends through WhatsApp, SMS or the share
sheet leave the app through the user's own apps. WholesaleMate does not send
messages from a server.

## Rules for engineers

1. **No new personal-data field, SDK or third-party service without updating
   the privacy policy first** (`web/privacy.html` and `lib/privacy_screen.dart`)
   and the Play Console Data safety form ([play store submission](../release/play-store-submission.md#data-safety-preparation)).
2. Never log customer fields, amounts or IDs. `debugPrint` of exceptions is
   allowed in debug builds only (`kDebugMode`).
3. Do not attach user identifiers, custom keys or logs to Crashlytics. If you
   need to, the policy's "Crash reports" section must change first.
4. Test data uses synthetic names and numbers. Never copy production data to a
   laptop, test project or issue tracker. Migration backups (`tool/backup-*.json`)
   contain real customer data: keep them encrypted, outside the repo folder, and
   delete them when the migration is verified.
5. Screenshots for bugs or store listings must use demo data.

## Retention and deletion

Records are kept while the account is in use. Deactivating a customer or
suspending an account keeps ledger history by design. Clients cannot delete
financial records ([ADR-0005](../adr/0005-financial-records-are-never-deleted-by-clients.md)),
so account deletion is a manual, audited operator task:
[account deletion procedure](../operations/account-deletion.md).

## Where to update when something changes

| Change | Update |
| --- | --- |
| New field holding personal data | Rules, [data model](../architecture/data-model.md), this inventory, `web/privacy.html`, `privacy_screen.dart`, Play Data safety, [account deletion](../operations/account-deletion.md) collection list |
| New collection | Same as above, plus deletion procedure table |
| New SDK or service | This inventory, policy "Storage and service providers", Data safety |
| Support address change | `privacy_screen.dart` (`supportEmail`), `login_screen.dart` (`developerEmail`), `web/privacy.html`, `web/delete-account.html`, Play listing |
