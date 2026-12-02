# Architecture overview

| | |
| --- | --- |
| Status | Current for release 1.0.0 (build 1) |
| Owner | Impact Sol engineering |
| Last reviewed | 1 December 2026 |

WholesaleMate is a Flutter client that talks directly to Firebase. There is no
application server: Firebase Authentication proves who the user is, and
Firestore security rules decide what they may read and write. The rules are the
backend. See [ADR-0002](../adr/0002-firebase-spark-plan-without-cloud-functions.md).

## System context

```mermaid
flowchart LR
  W[Wholesaler<br/>Android app or web] -->|Auth + Firestore SDK| FB
  C[System controller<br/>web or Android] -->|Auth + Firestore SDK| FB
  subgraph FB[Firebase project wholesalemate-24327]
    A[Authentication<br/>email + password]
    F[(Cloud Firestore<br/>firestore.rules)]
    H[Hosting<br/>web app, privacy.html,<br/>delete-account.html]
    CR[Crashlytics<br/>Android release only]
  end
  W -. WhatsApp / SMS / share .-> R[Retail customer]
  GH[GitHub Actions] -->|deploy on merge to main| H
```

| Actor | What they do |
| --- | --- |
| **System controller** | Operates the service. Invites wholesalers (optional; anyone may sign up), activates or suspends them, approves store requests, suspends stores, sends password-reset emails, sees service-wide figures. |
| **Wholesaler** | Runs one or more stores. Manages retail customers, sales, payments, dues, reports and statements for their own stores only. |
| **Retail customer** | Never signs in. Receives statements and due reminders through WhatsApp, SMS or the share sheet. |

## Platforms

| Target | Status |
| --- | --- |
| Android | Primary release target (Google Play, `com.impact_sol.wholesalemate`, min SDK 24, target SDK 36). Crashlytics enabled in release builds. |
| Web | Deployed to Firebase Hosting (`https://wholesalemate-24327.web.app`). Also serves the public privacy and account-deletion pages. |
| iOS, macOS, Linux, Windows | Flutter scaffolding only. Not configured in Firebase and not released. |

## Application layers

The source in `lib/` is currently a flat set of files. Logically it splits into
four layers, and dependencies only point downwards:

```mermaid
flowchart TB
  UI[Screens and widgets<br/>home_screen, controller_dashboard, login_screen,<br/>register_screen, reports_page, statement_screen,<br/>dialogs, widgets, privacy_screen]
  APP[App shell and controllers<br/>main.dart: AuthGate, RoleGate, WorkspaceRoutes<br/>app_lock, appearance, l10n/LocaleController]
  DOMAIN[Domain logic, pure Dart<br/>models, reports, statement, business_figures,<br/>accounting_calculator, formatting]
  DATA[Data services<br/>services.dart: AuthService, ProfileService,<br/>RegistrationService, FirestoreService,<br/>SystemControllerService]
  UI --> APP
  UI --> DOMAIN
  UI --> DATA
  APP --> DATA
  DATA --> DOMAIN
  DATA --> SDK[(Firebase SDKs)]
```

| Layer | Files | Rule |
| --- | --- | --- |
| Screens and widgets | `home_screen.dart`, `controller_dashboard.dart`, `login_screen.dart`, `register_screen.dart`, `reports_page.dart`, `statement_screen.dart`, `dialogs.dart`, `widgets.dart`, `privacy_screen.dart`, `theme.dart` | No direct `FirebaseFirestore` calls. Talk to a service. |
| App shell | `main.dart`, `app_lock.dart`, `appearance.dart`, `l10n/l10n.dart`, `crash_reporting.dart` | Session routing and app-wide settings. |
| Domain | `models.dart`, `reports.dart`, `statement.dart`, `business_figures.dart`, `accounting_calculator.dart`, `formatting.dart`, `customer_message.dart` | Pure logic. Unit-testable without Firebase. |
| Data | `services.dart` | The only place that knows collection names and write shapes. |

The planned move to a feature-first folder layout is described in
[ADR-0011](../adr/0011-feature-first-source-layout.md) and
[repository structure](../development/repository-structure.md).

## Session flow

`main()` initialises Firebase, starts crash reporting, and loads the app-lock,
language and appearance settings **before the first frame**, so a reopened app
can never show ledger data ahead of the lock screen.

```mermaid
stateDiagram-v2
  [*] --> Splash
  Splash --> Login: no Firebase user
  Splash --> RoleGate: signed in
  RoleGate --> EmailVerification: no users/{uid} profile yet, or wholesaler email not verified
  RoleGate --> Pending: status = pending (accounts from before open sign-up)
  RoleGate --> Suspended: inactive or suspended
  RoleGate --> ControllerDashboard: role = controller
  RoleGate --> HomeScreen: role = wholesaler and businessId == uid
  EmailVerification --> BusinessDetails: verified, no waiting invitation
  BusinessDetails --> RoleGate: profile and business created
  EmailVerification --> RoleGate: verified and invitation claimed
```

`AuthGate` listens to `authStateChanges`. `_RoleGate` listens to the
`users/{uid}` profile and keeps **one** service instance per session, so
profile updates never tear down the Firestore listeners underneath.
`WorkspaceRoutes` closes every pushed route when the workspace changes (for
example on sign-out or role change), so no screen from the previous session
survives.

## Wholesaler workspace

`HomeScreen` subscribes once to the wholesaler's own documents (business,
stores, store requests, customers, store-customer accounts, transactions). The
business document is read by id; every other query is filtered by `ownerId`. Everything on screen is derived in memory from
those streams:

- `LedgerView` scopes data to one store, or to **All stores** (every *active*
  store; suspended stores stay viewable on their own but are left out of
  combined totals).
- `LedgerBalances` computes each account's due from its opening balance plus
  signed transactions (sale = +, payment = −), using exact decimal arithmetic
  ([ADR-0009](../adr/0009-exact-money-arithmetic.md)).
- `LedgerReport` builds period summaries, trends, store tables, due ageing and
  follow-up lists.
- `statement.dart` builds customer statements; `statement_screen.dart` renders
  them as PDF, text, WhatsApp message or CSV.

Sections: Dashboard, Customers, Transactions, Dues, Reports, Calculator
(`AppSection` in `home_screen.dart`).

## Controller workspace

`ControllerDashboard` uses `SystemControllerService` to watch every business,
invite, store and store request, and computes per-business figures on demand
through `business_figures.dart` (`TenantLedgerSource`).

## Writes and offline behaviour

Firestore's local cache is on by default on Android. A write made offline is
applied locally at once but its future does not complete until the server
commits it. `acknowledgeWrite()` waits up to 8 seconds (`ackTimeout`) and returns
`WriteOutcome.synced` or `WriteOutcome.pending`, so the UI can say "saved" or
"saved on this device, will sync" honestly. Late rejections are still reported.
See [ADR-0008](../adr/0008-offline-writes-and-write-outcome.md).

Errors shown to users go through `friendlyWriteError()` and
`authenticationErrorMessage()`: backend error text is logged in debug builds
only and never shown to the user.

## Cross-cutting concerns

| Concern | Where | Notes |
| --- | --- | --- |
| Authorisation | `firestore.rules` | See [security model](../security/security-model.md). |
| Localisation | `lib/l10n/` | English and Bangla. See [localisation](../development/localization.md). |
| App lock | `app_lock.dart` | Device biometrics or PIN via `local_auth`; relocks after 1 minute in the background. |
| Crash reporting | `crash_reporting.dart` | Android release builds only; no user ID, custom keys or logs attached. |
| Theming | `theme.dart`, `appearance.dart` | Light, dark, system. |
| Messaging | `customer_message.dart` | WhatsApp (`wa.me`), SMS, copy or share; nothing is sent by the server. |

## Related documents

- [Data model](data-model.md)
- [Security model](../security/security-model.md)
- [Architecture decision records](../adr/README.md)
- Formal Software Design Description (IEEE 1016) — see [docs index](../README.md#formal-document-set)
