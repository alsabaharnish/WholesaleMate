# WholesaleMate Free Multi-Tenant Controller

WholesaleMate is a Flutter and Firebase wholesale ledger with two separated roles:

- **System controller**: operates the software service, invites wholesalers, edits profiles, approves or suspends access, monitors usage and sends password-reset emails.
- **Wholesaler**: manages only their own retailer customers, editable sales and
  payments, ledgers, dues, inactive customer records and an in-app accounting
  calculator.

This edition is designed for the Firebase **Spark plan** and does not use Cloud Functions.

## Free-plan controller workflow

1. The controller creates an invitation with business name, owner name, login email and phone.
2. The wholesaler opens the public app and selects **Complete wholesaler invitation**.
3. The wholesaler creates their own password using the exact invited email.
4. The account starts as `pending`.
5. The controller activates the account from the control center.
6. The controller can later edit the business profile, suspend/reactivate access, monitor business totals and send a Firebase password-reset email.

The controller cannot directly choose another user's password on the Spark plan. Password changes use Firebase's secure email reset flow.

## Local validation

```bash
flutterfire configure --project=wholesalemate-24327 --platforms=web
flutter clean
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
businesses
wholesalerInvites
customers
transactions
```

`customers.ownerId` and `transactions.ownerId` identify the owning wholesaler.
Customer status defaults to active for older records. Transaction edits keep
the original owner and creation time immutable. Firestore rules enforce tenant
isolation and controller-only administration.

Read `FREE_SPARK_SETUP.md` for the exact setup order.
