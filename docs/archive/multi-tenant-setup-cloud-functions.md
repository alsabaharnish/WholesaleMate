> **Archived and obsolete.** This describes an earlier design that used Cloud Functions and the Blaze plan. WholesaleMate no longer uses Cloud Functions (see [ADR-0002](../adr/0002-firebase-spark-plan-without-cloud-functions.md)). Do not follow these steps.

# WholesaleMate Multi-Tenant Controller Setup

This version separates two account types:

- **System controller**: owns and operates the WholesaleMate software service.
- **Wholesaler**: a paying/service customer who manages their own retailer shops, sales, payments and dues.

A wholesaler can never read another wholesaler's customers or transactions. The controller can read service-wide business summaries and can create, activate, suspend and reset passwords for wholesaler accounts.

## Final Firestore structure

```text
users/{uid}
businesses/{wholesalerUid}                    the umbrella account
stores/{storeId}                              ownerId = wholesalerUid
storeRequests/{requestId}                     ownerId = wholesalerUid
customers/{customerId}                        ownerId = wholesalerUid
storeCustomers/{storeId}_{customerId}         the per-store account
transactions/{transactionId}                  ownerId + storeId
```

The wholesaler's Firebase Authentication UID is also used as the business document ID and businessId.

A wholesaler owns one or more stores. `customers` holds only the shared
identity; every figure — opening balance, due, sales, payments, ledger — lives
on `storeCustomers` and `transactions`, scoped by `storeId`. The same customer
can be assigned to several stores without their money ever mixing.

Only a controller can create a `stores` document. Wholesalers file a
`storeRequests` entry and wait for approval, which is what makes the workflow
enforceable rather than advisory. A controller can suspend an individual store:
it stays readable so outstanding dues remain visible, but rejects every write.

## 1. Install packages

From the project root:

```bash
flutter pub get
cd functions
npm install
cd ..
```

## 2. Create the first system controller login

In Firebase Console:

1. Open **Authentication > Users**.
2. Create or select the email/password account that only you will use.
3. Copy its exact UID.
4. Open **Firestore Database**.
5. Create collection `users`.
6. Create document `users/YOUR_CONTROLLER_UID`.

Add these fields:

| Field | Type | Value |
| --- | --- | --- |
| `email` | string | Your controller login email |
| `displayName` | string | System Controller |
| `role` | string | controller |
| `active` | boolean | true |
| `businessId` | string | empty string |
| `createdAt` | timestamp | current time |
| `updatedAt` | timestamp | current time |

Do not create the controller through the public app. This one-time Firestore document is the root authorization record for the software owner.

## 3. Billing requirement for secure account creation

The controller dashboard creates Firebase Authentication users through protected callable Cloud Functions. Firebase requires a linked billing account (Blaze plan) to deploy Cloud Functions. You can still set budget alerts and the functions have `maxInstances: 10` configured.

In Firebase Console, upgrade `wholesalemate-24327` to Blaze before deploying functions.

## 4. Deploy rules, indexes and functions

From the project root:

```bash
firebase use wholesalemate-24327
firebase deploy --only firestore:rules,firestore:indexes,functions
```

The functions are deployed in `asia-south1` (Mumbai). The Flutter client calls the same region.

## 5. Run and test locally

```bash
flutter clean
flutter pub get
flutter run -d chrome
```

Log in with the controller email/password. The app should open **WholesaleMate Control Center**, not the wholesaler ledger dashboard.

## 6. Create the first wholesaler

In the controller dashboard:

1. Click **Add wholesaler**.
2. Enter business name, owner name, login email, phone and a temporary password.
3. Submit.

The callable function creates all of the following atomically:

```text
Firebase Authentication user
users/{newUid}        role = wholesaler
businesses/{newUid}   status = active
```

The wholesaler can then sign in with the created email and password. Their dashboard queries only documents where `ownerId` equals their UID.

## 7. Test tenant isolation

Create two wholesaler accounts:

```text
Wholesaler A
Wholesaler B
```

1. Log in as A and add a retailer customer and transaction.
2. Sign out.
3. Log in as B.
4. Confirm A's retailer customer and transaction are not visible.
5. Log in as controller and confirm both wholesalers appear in the control center.
6. Suspend A and confirm A sees the suspended-account screen after login.
7. Reactivate A and confirm access returns.

## 8. Existing data migration

Every existing `customers` and `transactions` document must contain an `ownerId` equal to the wholesaler Authentication UID that owns it.

If your current old admin login will become the system controller, do not keep business data assigned to the controller UID. Create a separate wholesaler account first, then change the legacy documents' `ownerId` to that wholesaler's UID.

For each existing transaction, ensure:

```text
transaction.ownerId == linked customer.ownerId
```

## 9. Deploy the web app

```bash
flutter build web --release
firebase deploy --only hosting
```

Or commit and push the changes if your GitHub Firebase Hosting workflow is already configured.

## Security design

- The controller role is stored in `users/{uid}`, not trusted from a typed email or client-side variable.
- Client code cannot create or edit `users` or `businesses` documents.
- Only callable Cloud Functions using the Firebase Admin SDK can create and manage wholesaler accounts.
- A wholesaler can query only documents owned by their UID.
- `ownerId` cannot be changed through a normal customer edit.
- A wholesaler can edit only their own transactions. The transaction owner and
  original creation timestamp remain immutable, and the linked customer must
  belong to the same wholesaler.
- Suspending a wholesaler immediately blocks Firestore data access even if their Firebase login session still exists.
