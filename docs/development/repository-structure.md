# Repository structure

What every top-level folder is for, and where new things go. Last reviewed
1 December 2026.

```text
WholesaleMate/
├── .github/                 CI workflows, PR and issue templates, CODEOWNERS
├── android/                 Android host app (package com.impact_sol.wholesalemate)
├── ios/ macos/ linux/ windows/   Flutter scaffolding — not configured or released
├── web/                     Web host files + public privacy.html, delete-account.html
├── lib/                     App source (Dart)            → see "lib/" below
├── test/                    Dart unit and widget tests
├── tool/                    Scripts and the Firestore rules test suite
│   ├── security-tests/      Emulator tests for firestore.rules (Node)
│   ├── l10n_merge.py        Merge ARB fragments + gen-l10n
│   ├── generate_android_firebase_config.py
│   └── migrate_multistore.js, verify_migration.js   one-off data migration
├── release-assets/          Play Store icon, feature graphic, screenshots, release notes
├── docs/                    Engineering documentation  → docs/README.md
├── firestore.rules          Security rules (the backend)
├── firestore.indexes.json   Composite indexes
├── firebase.json            Hosting + Firestore deploy config
├── firebase.test.json       Emulator config for rules tests only
├── pubspec.yaml / .lock     Dart dependencies (lock is committed)
├── analysis_options.yaml    Lints
├── l10n.yaml                gen-l10n config
├── skills-lock.json         Pinned AI-agent skills (installed copies are git-ignored)
└── README.md, CONTRIBUTING.md, CHANGELOG.md, SECURITY.md
```

## Placement rules

| You are adding… | Put it in |
| --- | --- |
| A screen, widget or dialog | `lib/` (see target layout below for new features) |
| Pure logic (calculations, formatting, parsing) | A pure-Dart file in `lib/` with no Flutter widget imports, plus a test |
| A Firestore read or write | `lib/services.dart` only |
| A user-visible string | `lib/l10n/src/<area>_en.arb` + `_bn.arb` |
| A test for `lib/foo.dart` | `test/foo_test.dart` |
| A rules test | `tool/security-tests/firestore.test.mjs` |
| A one-off or maintenance script | `tool/`, with a header comment explaining usage, dry-run by default |
| Documentation | `docs/<area>/`, linked from `docs/README.md` |
| A decision with lasting consequences | `docs/adr/NNNN-title.md` |
| Store listing material | `release-assets/` |
| Anything secret | **Nowhere in the repo.** See [security model](../security/security-model.md#secrets-and-configuration). |

## Naming

- Dart files and folders: `snake_case.dart`. Tests: `<subject>_test.dart`.
- Docs: `kebab-case.md` inside a topic folder. ADRs: `NNNN-short-title.md`.
- Branches: see [CONTRIBUTING](../../CONTRIBUTING.md#branches).

## `lib/` today

`lib/` is flat: 22 Dart files plus `l10n/`. The logical layers are described in
the [architecture overview](../architecture/overview.md#application-layers).
Three files are much larger than the rest and are the main structural debt:

| File | Lines (1 Dec 2026) | Contains |
| --- | --- | --- |
| `home_screen.dart` | ~5,900 | Wholesaler shell, every section, store switcher, flows |
| `controller_dashboard.dart` | ~2,800 | Controller console |
| `dialogs.dart` | ~2,800 | Customer, transaction and store-request forms |

## `lib/` target layout (proposed)

[ADR-0011](../adr/0011-feature-first-source-layout.md) proposes moving to a
feature-first layout **after** release 1.0.0 ships, in a dedicated pull request
with no behaviour changes:

```text
lib/
├── main.dart
├── app/            app.dart, auth_gate.dart, role_gate.dart, workspace_routes.dart, theme.dart
├── core/
│   ├── data/       services split per area (auth, profile, registration, ledger, controller)
│   ├── domain/     models/, ledger_balances.dart, ledger_view.dart, money.dart
│   └── utils/      formatting.dart
├── features/
│   ├── auth/       login, register, invitation verification
│   ├── ledger/     home shell, dashboard, customers, transactions, dues
│   ├── reports/    reports.dart, reports_page.dart
│   ├── statements/ statement.dart, statement_screen.dart, customer_message.dart
│   ├── calculator/
│   ├── controller/ controller dashboard, business_figures.dart
│   └── settings/   app_lock, appearance, language, privacy
├── shared/widgets/ widgets.dart, dialog shell, form sections
└── l10n/
```

`test/` will mirror the same folders.

## Housekeeping done on 1 December 2026

- Moved obsolete root files (`APPLY_*.txt`, `FREE_SPARK_SETUP.md`,
  `MULTI_TENANT_SETUP.md`) and the superseded 13 November verification report
  to `docs/archive/`.
- Grouped `docs/` into `architecture/`, `security/`, `development/`,
  `release/`, `operations/`, `adr/`, `assets/`, `archive/`; renamed files to kebab-case.
- `.gitignore` now covers `.DS_Store`, `*.log`, installed agent skills
  (`.agents/`, `.claude/skills/`) and `.claude/settings.local.json`.
- Added `.editorconfig`.
