# WholesaleMate documentation

Start here. Every engineering document for WholesaleMate is listed below.
Owner: Impact Sol engineering. Last reviewed 1 December 2026.

## By role

| I want to… | Read |
| --- | --- |
| Get the app running | [Development setup](development/setup.md) |
| Understand how it works | [Architecture overview](architecture/overview.md) → [Data model](architecture/data-model.md) |
| Change code | [CONTRIBUTING](../CONTRIBUTING.md), [Coding standards](development/coding-standards.md), [Testing](development/testing.md) |
| Change Firestore rules or data | [Security model](security/security-model.md), [Data model](architecture/data-model.md#changing-the-schema) |
| Ship a release | [Release process](release/release-process.md) → [Android release](release/android-release.md) |
| Run the service | [Controller administration](operations/controller-administration.md) |
| Handle an outage or breach | [Incident response](operations/incident-response.md) |

## Contents

**Architecture**
- [Architecture overview](architecture/overview.md) — context, layers, session flow, offline behaviour
- [Data model](architecture/data-model.md) — every collection, field and limit
- [Architecture decision records](adr/README.md) — why things are the way they are

**Security and privacy**
- [Security model](security/security-model.md) — roles, rule invariants, secrets, open risks
- [Privacy and data handling](security/privacy-and-data-handling.md) — data inventory, engineer rules
- [Security audit record](security/security-audit.json) — rules audit, 23 November 2026

**Development**
- [Setup](development/setup.md)
- [Repository structure](development/repository-structure.md)
- [Coding standards](development/coding-standards.md)
- [Testing](development/testing.md)
- [Localisation](development/localization.md)

**Release**
- [Release process](release/release-process.md) — versioning, branches, checklist, rollback
- [Android release](release/android-release.md) — signing, building, verifying the bundle
- [Play Store submission](release/play-store-submission.md) — listing copy, Data safety, owner actions
- [Play Store readiness](release/play-store-readiness.md) — current blockers for 1.0.0
- Store assets: [`release-assets/`](../release-assets/README.md)

**Operations**
- [Controller administration](operations/controller-administration.md)
- [Account deletion](operations/account-deletion.md)
- [Incident response](operations/incident-response.md)
- [Data migration](operations/data-migration.md)

**Brand**
- [Brand book](brand/README.md) — name, logo, colour, type, writing, components, and how WholesaleMate sits under Impact Sol
- Logo files: [`docs/brand/logos/`](brand/logos/README.md)

**Reference**
- [Glossary](glossary.md)
- [Changelog](../CHANGELOG.md)
- [Archive](archive/README.md) — superseded documents, kept for history

## Formal document set

Standards-based documents for release 1.0.0 (version 1.0, 23 November 2026),
prepared by Al Sabah Arnish for Impact Sol. They describe the system at commit
`72c4cdf`; the in-repo docs above are kept current with the code and win if the
two differ until the formal set is revised.

| Document | Standard | Link |
| --- | --- | --- |
| Software Requirements Specification | ISO/IEC/IEEE 29148:2018 | https://claude.ai/artifact/XwNDNKhHSUdDkBAq9QSXc9 |
| Software Design Description | IEEE 1016-2009 | https://claude.ai/artifact/J1xCT3TE6f7DhosUHSt9LX |
| Test Plan and Test Report | ISO/IEC/IEEE 29119-3:2021 | https://claude.ai/artifact/1whPxakMDUXWMHbAFUUqS8 |
| User Manual | — | https://claude.ai/artifact/JbHDcqxe7kgzc1Fz99nPTz |
| Operations and Release Runbook | — | https://claude.ai/artifact/DkQpzZxjAqHUGBMaCZh8GP |

## Keeping docs current

- Docs change in the same PR as the code they describe.
- Each page states what it covers; update its "last reviewed" date when you verify it.
- Superseded pages move to `archive/` with a note saying what replaced them.
