# WholesaleMate

WholesaleMate is a responsive wholesale customer ledger built with the exact architecture specified in Section 6 of the project document:

- Frontend: Flutter
- Authentication: Firebase Authentication
- Database: Cloud Firestore
- Hosting: Firebase Hosting
- Platforms: Web, Android and iOS from one Dart codebase

## Included features

- Secure admin credential login
- Responsive dashboard for mobile, tablet, laptop and desktop
- Customer and shop registration
- Customer information editing without breaking ledger history
- Required shop, owner, location and mobile fields
- Optional NID, Bkash, WhatsApp, opening due and notes
- "Use primary mobile" behavior for Bkash and WhatsApp
- Unified red SELL and green PAYMENT entry flow
- Automatic due calculation
- Real-time Firestore updates
- Individual customer ledger
- Search and highest-due sorting
- Prepared WhatsApp payment reminders
- Firestore security rules restricted to approved admin accounts

Inventory, invoices, employee roles and advanced reports are intentionally excluded because the source document places them in the future roadmap.

## 1. Requirements

Install:

- Flutter SDK with Dart 3.6 or newer
- Chrome for web development
- Node.js and the Firebase CLI
- A Google account for Firebase

Check Flutter:

```bash
flutter doctor
```

## 2. Install project packages

Open this folder in VS Code, then run:

```bash
flutter pub get
```

The downloadable package contains the web runner. To add or refresh Android and iOS runner folders, run:

```bash
flutter create . --platforms=web,android,ios
```

This keeps the application code inside `lib/` as the shared source of truth.

## 3. Create and connect Firebase

Install the official tools:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

Create a Firebase project at <https://console.firebase.google.com>, then from this project folder run:

```bash
flutterfire configure
```

Choose your Firebase project and select Web, Android and iOS. This replaces `lib/firebase_options.dart` with the correct non-secret Firebase configuration.

Copy `.firebaserc.example` to `.firebaserc` and replace `your-firebase-project-id` with the real project ID.

## 4. Enable admin credential login

In Firebase Console:

1. Open **Authentication**.
2. Click **Get started**.
3. Open **Sign-in method**.
4. Enable **Email/Password**.
5. Open **Users** and create the admin account.

For username login, create this Firebase email identity:

```text
sobujkhan@wholesalemate.app
```

The admin can enter only `sobujkhan` on the login screen. WholesaleMate converts it internally to the Firebase email identity. A normal email address can also be used directly.

Use a new strong password. Do not reuse the weak password previously shared in chat.

## 5. Approve the administrator in Firestore

Authentication confirms identity. The Firestore admin document authorizes access to business data.

1. Copy the admin user's **UID** from Firebase Authentication.
2. Open **Firestore Database** and create the database in production mode.
3. Create a collection named `admins`.
4. Create a document whose document ID is the exact Firebase Authentication UID.
5. Add an optional field such as `role` with the value `owner`.

The included rules permit business data access only when `admins/{uid}` exists.

## 6. Deploy Firestore rules

From the project folder:

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

## 7. Run locally

```bash
flutter run -d chrome
```

Sign in with the username and password created in Firebase Authentication.

## 8. Validate before deployment

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

## 9. Publish to Firebase Hosting

```bash
firebase deploy --only hosting
```

Firebase will return an address similar to:

```text
https://your-project-id.web.app
```

No ChatGPT login is involved. The public link opens WholesaleMate's own Firebase credential login, and Firestore data remains protected by the admin account and security rules.

## Firestore collections

### `customers`

| Field | Type | Required |
| --- | --- | --- |
| `shopName` | string | Yes |
| `ownerName` | string | Yes |
| `location` | string | Yes |
| `phone` | string | Yes |
| `nid` | string | No |
| `bkashNumber` | string | No |
| `whatsappNumber` | string | No |
| `openingBalance` | number | No |
| `notes` | string | No |
| `createdAt` | timestamp | Yes |
| `updatedAt` | timestamp | Yes |

### `transactions`

| Field | Type | Required |
| --- | --- | --- |
| `customerId` | string | Yes |
| `type` | `sell` or `payment` | Yes |
| `description` | string | Yes |
| `amount` | number | Yes |
| `date` | timestamp | Yes |
| `paymentMethod` | string | Payment entries |
| `createdAt` | timestamp | Yes |

### `admins`

The document ID is the authorized Firebase user's UID. Client code cannot create or change admin documents under the supplied security rules.

## Security decisions

- Customer and transaction collections are not publicly readable.
- Only authenticated users with a matching `admins/{uid}` document can access them.
- Transactions cannot be edited or deleted from the client, preserving ledger history.
- Customer details can be edited while their document ID remains unchanged, so every transaction stays linked.
- Firebase configuration identifiers are not passwords. Admin passwords remain inside Firebase Authentication and are never stored in source code.

