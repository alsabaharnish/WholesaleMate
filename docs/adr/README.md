# Architecture decision records

An ADR records one significant decision: the context, the choice and its
consequences. ADRs are immutable once accepted; to change a decision, write a
new ADR that supersedes the old one and update the old one's status line.

Decisions 0002–0010 were made during 2026 development and recorded
retroactively on 1 December 2026 from the code, rules and commit history.

| # | Decision | Status |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Record architecture decisions | Accepted |
| [0002](0002-firebase-spark-plan-without-cloud-functions.md) | Firebase Spark plan, no Cloud Functions; rules are the backend | Accepted |
| [0003](0003-flat-collections-with-ownerid-tenancy.md) | Flat top-level collections with `ownerId` tenancy | Accepted |
| [0004](0004-multi-store-shared-customer-identity.md) | Multi-store: shared customer identity, per-store accounts | Accepted |
| [0005](0005-financial-records-are-never-deleted-by-clients.md) | Financial records are never deleted by clients | Accepted |
| [0006](0006-invitation-only-onboarding.md) | Invitation-only onboarding with controller approval | Superseded by 0012 |
| [0007](0007-flutter-built-in-state-management.md) | Flutter built-in state management | Accepted |
| [0008](0008-offline-writes-and-write-outcome.md) | Offline writes reported as synced or pending | Accepted |
| [0009](0009-exact-money-arithmetic.md) | Exact money arithmetic, two-decimal limit | Accepted |
| [0010](0010-localization-with-arb-fragments.md) | Localisation with per-area ARB fragments | Accepted |
| [0011](0011-feature-first-source-layout.md) | Feature-first source layout | Proposed |
| [0012](0012-open-sign-up-with-store-approval.md) | Open sign-up; store approval is the gate | Accepted |

New ADR: copy [`0000-template.md`](0000-template.md) to the next number and open a PR.
