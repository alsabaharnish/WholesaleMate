# Security model

| | |
| --- | --- |
| Status | Current for release 1.0.0 |
| Enforced by | `firestore.rules`, Firebase Authentication |
| Tested by | `tool/security-tests/firestore.test.mjs` (CI: `firestore-rules-checks.yml`) |
| Audit record | [`security-audit.json`](security-audit.json) |
| Last reviewed | 1 December 2026 |

WholesaleMate has no server of its own. **Every guarantee in this document is
enforced by Firestore security rules**, because any client (including a
modified one) can call Firestore directly. UI checks are for usability only and
are never relied on for security.

## Trust boundaries and roles

| Principal | How identified | Can do |
| --- | --- | --- |
| Anonymous | No Auth token | Nothing in Firestore. Can read public Hosting pages. |
| Signed-in, no profile | Auth token, no `users/{uid}` | Verified email only: claim a waiting invitation, or, with none, create their own profile and business. |
| Wholesaler | `users/{uid}.role == 'wholesaler'`, `active`, `status == 'active'`, `businessId == uid`, **email verified** | Read and write own tenant data (`ownerId == uid`). File store requests. |
| Controller | `users/{uid}.role == 'controller'` and `active` | Read all tenants. Administer businesses, invites, stores, store requests. Cannot write ledger data. |
| Trusted administrator | Firebase Console / Admin SDK | Create controllers, delete data (account deletion), migrations. Bypasses rules. |

Controllers are trusted operators with intentional cross-tenant read access.
They can only be created by a trusted administrator, never through the app.

## Invariants the rules enforce

**Tenant isolation**
1. A wholesaler can read or write a document only if its `ownerId` is their own UID.
2. A catch-all `match /{document=**}` denies anything not explicitly allowed.

**Identity and privilege**
3. `role` and `businessId` on `users` are immutable; nobody can promote themselves.
4. Self-registration needs a verified token email and creates `users/{uid}` and
   `businesses/{uid}` **in one batch**, both `active`, with no store. A waiting
   `wholesalerInvites/{email}` must be claimed in that batch rather than
   bypassed; without one, `createdBy` is the user's own UID
   ([ADR 0012](../adr/0012-open-sign-up-with-store-approval.md)).
5. Only a controller can activate, suspend or edit a business.

**Stores**
6. Only a controller can create a store or change its name or status. Wholesalers file a `storeRequests` entry instead, at most one pending at a time: each request moves `storeRequestSlots/{uid}` onto itself in the same batch, and the slot moves only once its request has been decided.
7. A suspended store stays readable but accepts no writes to itself, its accounts or its transactions.

**Financial integrity**
8. Money must be positive (or zero for opening balances), at most 100,000,000, with at most two decimal places.
9. `ownerId`, `storeId` and `createdAt` on a transaction never change, so an entry can be corrected but never moved to another store's books.
10. New entries require an active store, an active store membership and an active customer.
11. A transaction date cannot be set in the future (existing future dates stay correctable).
12. **No client can delete** a user, business, store, store request, customer, store-customer account or transaction ([ADR-0005](../adr/0005-financial-records-are-never-deleted-by-clients.md)).

**Schema**
13. Every collection has `hasAll`/`hasOnly` key checks and length limits, so clients cannot add unexpected fields or oversized values.

Each invariant has at least one emulator test. The suite covers anonymous
access, cross-tenant reads, self-promotion, invitation claiming, suspended
stores and wholesalers, money validation, entry moves, future dates, inactive
customers and the rules' document-lookup budget.

## Rule cost budget

Firestore allows at most 10 document lookups (`get`/`exists`) per request (20
for batched writes across documents). A transaction create uses four. Batch
writes that link a customer to many stores are chunked to **8 links per batch**
to stay inside the budget; keep that limit if you add lookups.

## Client-side protections

| Protection | Where |
| --- | --- |
| App lock (biometrics or device PIN) before any ledger data is shown; relock after 1 minute in background | `app_lock.dart` |
| Android backup disabled (`allowBackup="false"`); ledger caches and local auth also excluded from device transfer | `AndroidManifest.xml`, `res/xml/backup_rules.xml`, `res/xml/data_extraction_rules.xml` |
| Cleartext HTTP blocked | `AndroidManifest.xml` |
| Session routes and snackbars removed on sign-out or account change | `WorkspaceRoutes` in `main.dart` |
| CSV export neutralises spreadsheet formulas (`=`, `+`, `-`, `@`) | `csvField()` in `statement.dart` |
| Backend error text never shown to users | `friendlyWriteError()` in `services.dart` |
| Crash reports carry no user ID, custom keys or logs | `crash_reporting.dart` |

## Secrets and configuration

| Item | Secret? | Where it lives |
| --- | --- | --- |
| `lib/firebase_options.dart`, `.firebaserc` | No: Firebase client config is public by design. Access is controlled by rules. | Git |
| `android/app/google-services.json` | No, but ignored so each machine downloads the right one | Local; CI regenerates it with `tool/generate_android_firebase_config.py` |
| `android/upload-keystore.jks`, `android/key.properties` | **Yes** | Local only (ignored). Must be backed up in a password manager or vault. Losing it blocks Play updates until Google resets the upload key. |
| `FIREBASE_SERVICE_ACCOUNT_WHOLESALEMATE_24327` | **Yes** | GitHub Actions secret, used only by the Hosting deploy workflows |
| Service-account JSON for `tool/` scripts | **Yes** | Never in the repo (`tool/*serviceAccount*.json` is ignored). Prefer `gcloud auth application-default login`. |
| `tool/backup-*.json` | **Yes — real customer data** | Ignored. Move to encrypted storage outside the repo folder and delete when no longer needed. |

## Known risks and open items

From the [security audit](security-audit.json) and the [Play Store readiness review](../release/play-store-readiness.md):

| Risk | Severity | Mitigation / status |
| --- | --- | --- |
| Quota exhaustion on the Spark plan: the controller dashboard listens to every tenant, and rules cannot cap document counts | Medium | Open. Enable App Check (Play Integrity) with Firestore enforcement; move controller totals to aggregate or paginated queries as data grows. |
| Quota exhaustion from one large tenant: a wholesaler's workspace listens to all of its customers and entries (`watchCustomers`, `watchTransactions`), and Firestore re-reads the whole result when a listener resumes after 30 minutes. About 12,000 entries opened five times a day is 60,000 reads, above the Spark plan's 50,000 a day for the whole project | Medium, grows with data | Open. Listen to a recent window of entries and take per-account balances from `count()`/`sum()` aggregates, as `business_figures.dart` already does for the controller; or move to Blaze with budget alerts. |
| Username logins map to `<username>@wholesalemate.app`; if someone registers that domain they receive password-reset mail | High if any controller uses a username | Owner to confirm. Use real Impact Sol mailboxes for every controller. |
| Legacy amounts with more than two decimals cannot be re-saved until corrected | Low | By design; correct on edit. |
| Firebase Auth, IAM, App Check and billing settings are outside this repo | — | Review in the Firebase and Google Cloud consoles each release. |

## Changing the rules

1. Write or update a failing test in `tool/security-tests/firestore.test.mjs`.
2. Change `firestore.rules`. Keep the comment block at the top in sync with the schema.
3. Run the suite locally ([testing](../development/testing.md#firestore-rules-tests)).
4. Update [data model](../architecture/data-model.md) and this page.
5. A reviewer must approve any rules change (see `CODEOWNERS`).
6. Deploy rules with `firebase deploy --only firestore:rules` **before** releasing a client that depends on them.

Report vulnerabilities as described in [`SECURITY.md`](../../SECURITY.md).
