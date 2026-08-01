# WholesaleMate

WholesaleMate is a Flutter and Firebase wholesale ledger with two securely separated account types:

- **System controller**: operates the software service and manages wholesaler accounts.
- **Wholesaler**: manages only their own retailer customers, sales, payments, ledgers and dues.

The application follows the approved stack:

- Flutter frontend for Web, Android and iOS
- Firebase Authentication
- Cloud Firestore
- Firebase Cloud Functions for privileged wholesaler account management
- Firebase Hosting

## Included features

### System controller

- Separate control-center dashboard
- Controller-only role routing after login
- Create Firebase login accounts for wholesalers
- Monitor and edit all wholesaler accounts
- See per-wholesaler retailer count, transaction count, sales and outstanding due
- Activate or suspend wholesaler access
- Set a temporary wholesaler password

### Wholesaler

- Isolated customer/store records
- Customer information editing
- Optional Bkash and WhatsApp numbers
- Unified SELL and PAYMENT entry
- Automatic due calculation
- Customer ledger and WhatsApp reminder
- Real-time data synchronization

## Start here

Read [MULTI_TENANT_SETUP.md](MULTI_TENANT_SETUP.md) and complete the steps in order.

## Local validation

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

Validate the Cloud Functions source:

```bash
cd functions
npm install
node --check index.js
cd ..
```

## Deploy

```bash
firebase deploy --only firestore:rules,firestore:indexes,functions
flutter build web --release
firebase deploy --only hosting
```

## Main collections

```text
users
businesses
customers
transactions
```

`customers.ownerId` and `transactions.ownerId` identify the owning wholesaler. The Firestore rules enforce tenant isolation and controller-only service administration.
