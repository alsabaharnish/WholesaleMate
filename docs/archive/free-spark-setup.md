> **Archived 1 December 2026.** Original Spark-plan setup notes. Current setup lives in [../development/setup.md](../development/setup.md) and [../operations/controller-administration.md](../operations/controller-administration.md).

# WholesaleMate Spark Plan Setup

## 1. Keep Firebase on Spark

Do not deploy Cloud Functions. This version uses only:

- Firebase Authentication
- Cloud Firestore
- Firebase Hosting
- Flutter Web

## 2. Configure Firebase

From the project folder:

```bash
flutterfire configure --project=wholesalemate-24327 --platforms=web
```

## 3. Create the controller login

In Firebase Console:

1. Open **Authentication > Users**.
2. Create or select your private controller email/password account.
3. Copy its UID.
4. Open **Firestore Database**.
5. Create `users/YOUR_CONTROLLER_UID` with:

| Field | Type | Value |
| --- | --- | --- |
| email | string | controller email |
| displayName | string | System Controller |
| role | string | controller |
| active | boolean | true |
| status | string | active |
| businessId | string | empty string |
| createdAt | timestamp | current time |
| updatedAt | timestamp | current time |

## 4. Deploy security rules and indexes

```bash
firebase use wholesalemate-24327
firebase deploy --only firestore:rules,firestore:indexes
```

## 5. Build and run

```bash
flutter clean
flutter pub get
flutter analyze
flutter build web --release
flutter run -d chrome
```

## 6. Add a wholesaler for free

1. Sign in with the controller account.
2. Select **Invite wholesaler**.
3. Enter business name, owner name, login email and phone.
4. Share the public WholesaleMate link with the wholesaler.
5. The wholesaler selects **Complete wholesaler invitation** and creates a password.
6. The wholesaler opens Firebase's verification email, follows the link, then returns to finish registration.
7. The verified account appears as `pending` in the controller dashboard.
8. Select **Activate account**.

## 7. Controller features on Spark

- Invite wholesalers
- Edit business name, owner name and phone
- Activate and suspend access
- Monitor retailer count, transactions, sales and dues
- Send password-reset email

Changing another user's Authentication email or directly setting another user's password requires privileged server-side Admin SDK access. The free version therefore locks the login email and uses Firebase password-reset emails.

## 8. Deploy Hosting

```bash
flutter build web --release
firebase deploy --only hosting
```

Public URL:

```text
https://wholesalemate-24327.web.app
```
