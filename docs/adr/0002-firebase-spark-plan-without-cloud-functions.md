# 0002. Firebase Spark plan, no Cloud Functions; rules are the backend

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

An earlier design created wholesaler accounts through callable Cloud Functions,
which require the paid Blaze plan (archived in
`docs/archive/multi-tenant-setup-cloud-functions.md`). The service must run at
zero fixed cost while it finds customers.

## Decision

Run on the Firebase **Spark** plan with Authentication, Firestore, Hosting and
Crashlytics only. No Cloud Functions and no other server. All authorisation and
validation live in `firestore.rules`. Wholesalers create their own Auth account
and claim an invitation; controllers use Firebase's password-reset email instead
of setting passwords.

## Consequences

- Zero fixed cost; simple deployment.
- Rules carry the full security burden and must be tested exhaustively (emulator suite in CI).
- No server-side aggregation, scheduled jobs, emails or Admin SDK actions from
  the app. Controllers cannot change a user's login email. Account deletion is manual.
- Project-wide free quotas are shared by all tenants (see security model, open risks).
- Revisit when any of these become a real limit; moving to Blaze needs a new ADR.
