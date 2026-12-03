# Data model

| | |
| --- | --- |
| Status | Current for release 1.0.0 |
| Source of truth | `firestore.rules` (validators) and `lib/models.dart` (readers and writers) |
| Last reviewed | 2 December 2026 |

All collections are **top level** in the default Firestore database. Tenancy is
expressed by an `ownerId` field (the wholesaler's Firebase Auth UID), not by
nesting ([ADR-0003](../adr/0003-flat-collections-with-ownerid-tenancy.md)).
If this page and `firestore.rules` ever disagree, the rules win; fix this page.

## Entity relationships

```mermaid
erDiagram
  USERS ||--o| BUSINESSES : "uid = businessId (wholesaler)"
  WHOLESALER_INVITES |o--o| USERS : "claimedBy"
  BUSINESSES ||--o{ STORES : "ownerId"
  BUSINESSES ||--o{ STORE_REQUESTS : "ownerId"
  BUSINESSES ||--o| STORE_REQUEST_SLOTS : "uid"
  STORE_REQUEST_SLOTS |o--|| STORE_REQUESTS : "requestId"
  BUSINESSES ||--o{ CUSTOMERS : "ownerId"
  STORES ||--o{ STORE_CUSTOMERS : "storeId"
  CUSTOMERS ||--o{ STORE_CUSTOMERS : "customerId"
  STORE_CUSTOMERS ||--o{ TRANSACTIONS : "storeId + customerId"
  STORE_REQUESTS |o--o| STORES : "storeId once approved"
```

A **customer** is a shared identity (name, phone, NID). It holds no money.
Money lives on the **store-customer account** and its **transactions**, so the
same retailer can owe two stores of one wholesaler separate amounts that never
mix ([ADR-0004](../adr/0004-multi-store-shared-customer-identity.md)).

## Collections

Field limits below are enforced by the rules. Every document also carries
`createdAt` and `updatedAt` server timestamps; `createdAt` must equal
`request.time` on create and never changes.

### `users/{uid}`

The authorisation record for every signed-in person.

| Field | Type | Notes |
| --- | --- | --- |
| `email` | string, 3–254 | Must equal the Auth token email on self-registration. |
| `displayName` | string, 1–120 | |
| `role` | `controller` \| `wholesaler` | Immutable. Controllers are created by hand ([controller administration](../operations/controller-administration.md)). |
| `active` | bool | Must be `true` exactly when `status == 'active'`. |
| `status` | `pending` \| `active` \| `suspended` | |
| `businessId` | string ≤128 | Wholesaler: equals own `uid`. Controller: empty string. Immutable. |

Read: the user themselves or a controller. Create: wholesaler self-registration
only, with a verified email, in the same batch as `businesses/{uid}` (and the
invite claim when a waiting invite exists). Update: controller. Delete: never.

### `businesses/{uid}`

The wholesaler umbrella account (for example "Khan Trade"). Document id = the wholesaler's UID.

| Field | Type | Notes |
| --- | --- | --- |
| `businessName` | string, 1–160 | Copied from the invite on registration, or typed at sign-up. |
| `ownerName` | string, 1–120 | |
| `email` | string, 3–254 | Immutable. |
| `phone` | string, 7–32 | |
| `status` | `pending` \| `active` \| `suspended` | Transitions: pending → active/suspended; active ↔ suspended. |
| `createdBy` | string ≤128 | Controller UID from the invite, or the wholesaler's own UID for a sign-up without one. Immutable. |

### `wholesalerInvites/{email}`

Document id = the normalised (lower-case) invited email.

| Field | Type | Notes |
| --- | --- | --- |
| `businessName`, `ownerName`, `email`, `phone` | strings | Same limits as `businesses`. |
| `status` | `invited` \| `registered` \| `cancelled` | invited → registered/cancelled; cancelled → invited. |
| `createdBy` | string 1–128 | Controller UID. |
| `claimedBy` | string ≤128 | Empty until registered, then the wholesaler UID. |
| `registeredAt` | timestamp \| null | Set only when `registered`. |

### `stores/{storeId}`

One wholesale store (for example "Khan Glass"). Only a controller can create one.

| Field | Type | Notes |
| --- | --- | --- |
| `ownerId` | string 1–128 | Wholesaler UID. |
| `storeName` | string 1–160 | Controller-only edit. |
| `ownerName` | string 1–120 | |
| `location` | string ≤300 | |
| `phone` | string 7–32 | |
| `notes` | string ≤2000 | |
| `status` | `pending` \| `active` \| `suspended` | Controller-only. A suspended store is readable but accepts no writes to it or its entries. |
| `createdBy`, `approvedBy` | string ≤128 | Controller UIDs. |

### `storeRequests/{requestId}`

A wholesaler's application to open a store.

| Field | Type | Notes |
| --- | --- | --- |
| `ownerId`, `storeName`, `ownerName`, `location`, `phone`, `notes` | | Same limits as `stores`. |
| `status` | `pending` \| `approved` \| `rejected` | Wholesaler creates as `pending`; only a controller moves it on. |
| `rejectionReason` | string ≤500 | Only on `rejected`. |
| `reviewedBy`, `reviewedAt` | string, timestamp | Set when reviewed. |
| `storeId` | string ≤128 | Set only on `approved`; the store created in the same batch. |

### `storeRequestSlots/{uid}`

Limits a wholesaler to one pending store request
([ADR 0012](../adr/0012-open-sign-up-with-store-approval.md)).

| Field | Type | Notes |
| --- | --- | --- |
| `requestId` | string 1–128 | The wholesaler's latest store request. |
| `updatedAt` | timestamp | Server time of the move. |

Read: the wholesaler or a controller. Create/update: the wholesaler, only in the
same batch that creates the request it names, and an update only once the
request it named before is no longer `pending`. Delete: never.

### `customers/{customerId}`

Shared retailer identity. Holds no money.

| Field | Type | Notes |
| --- | --- | --- |
| `ownerId` | string 1–128 | Immutable. |
| `shopName` | string 1–160 | |
| `ownerName` | string 1–120 | |
| `location` | string 1–300 | |
| `phone` | string 10–32 | Normalised Bangladesh number (`normalizeBangladeshPhone`). |
| `nid` | string ≤80 | National ID number. Personal data — see [privacy and data handling](../security/privacy-and-data-handling.md). |
| `bkashNumber`, `whatsappNumber` | string ≤32 | Optional. |
| `notes` | string ≤2000 | |
| `active` | bool, optional | Missing on legacy documents, which count as active. |

### `storeCustomers/{storeId}_{customerId}`

The customer's account **at one store**. The id is derived from its own fields,
so a customer cannot be linked to the same store twice and membership is one
`exists()` check.

| Field | Type | Notes |
| --- | --- | --- |
| `ownerId`, `storeId`, `customerId` | strings 1–128 | All three immutable. |
| `openingBalance` | number, 0 – 100,000,000, max 2 decimals | Due carried in from before WholesaleMate. |
| `notes` | string ≤2000 | Store-specific notes. |
| `active` | bool | `false` = removed from the store; history is kept. |
| `creditLimit` | number, 0 – 100,000,000, max 2 decimals, optional | The most the customer may owe this store. `0` or missing = no limit. A sale above it is warned about, never refused. |
| `promiseDate` | timestamp or null, optional | The day the customer promised to pay, stored at local midnight. Ignored while the account owes nothing. |

`creditLimit` and `promiseDate` are the **account terms**. They are missing on
accounts saved before 2 December 2026, are never written when an account is
created or its profile edited, and have their own write
(`FirestoreService.updateAccountTerms`), so terms set on one phone and an
opening balance corrected on another cannot overwrite each other.

### `transactions/{transactionId}`

One ledger entry.

| Field | Type | Notes |
| --- | --- | --- |
| `ownerId`, `storeId` | strings | Immutable: an entry can be corrected, never moved to another store's books. |
| `customerId` | string | Can be changed only to another active member of the same store. |
| `type` | `sell` \| `payment` | |
| `description` | string 1–200 | |
| `amount` | number, > 0 and ≤ 100,000,000, max 2 decimals | Always positive; sign comes from `type`. |
| `date` | timestamp | Stored at local midnight. Cannot be set in the future. |
| `paymentMethod` | string ≤50 | Empty for `sell`; required for `payment`. |

### `admins/{uid}`

Legacy bootstrap marker. Readable by its owner, never writable from a client.
New code must not depend on it.

## Derived values (never stored)

| Value | Formula | Code |
| --- | --- | --- |
| Account due | `openingBalance + Σ sell − Σ payment` for that `storeId_customerId` | `LedgerBalances` |
| Customer due across stores | Sum of the customer's account dues in the current scope | `LedgerBalances` |
| Combined totals | Only **active** stores | `LedgerView(storeId: null)` |
| Business figures (controller) | Per wholesaler totals | `business_figures.dart` |
| Promise standing, over-limit amount | Per customer, from the accounts in view that still owe | `accountStandings` in `account_terms.dart` |
| Debt age | Days since the last payment towards the *current* debt, or since that debt began | `dueAges` in `reports.dart` |

A positive due means the customer owes the store; negative means an advance.

## Indexes

Defined in `firestore.indexes.json`:

| Collection | Fields |
| --- | --- |
| `customers` | `ownerId` ↑, `createdAt` ↓ |
| `transactions` | `ownerId` ↑, `createdAt` ↓ |
| `transactions` | `ownerId` ↑, `storeId` ↑, `customerId` ↑, `type` ↑ |

Deploy with `firebase deploy --only firestore:indexes`.

## Changing the schema

1. Update `firestore.rules` validators and transitions first, and add security
   tests in `tool/security-tests/firestore.test.mjs`.
2. Update the model's reader (tolerate missing or wrongly typed fields: the
   readers in `models.dart` never throw) and writer.
3. If existing documents need a new shape, write a migration script in `tool/`
   with a dry-run mode, following [data migration](../operations/data-migration.md).
4. Update this page and add an ADR if the change alters a design decision.
5. Deploy rules **before** shipping a client that writes the new shape.
