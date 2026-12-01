# 0005. Financial records are never deleted by clients

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

A ledger is only trustworthy if history cannot silently disappear. Mistakes
still need fixing, and customers stop trading.

## Decision

Rules set `allow delete: if false` on users, businesses, stores, store requests,
customers, store-customer accounts and transactions. Mistakes are corrected by
editing an entry (owner, store and creation time stay fixed). Removing a
customer from a store deactivates the account and keeps its history.
Deleting data is an audited operator task done with admin access
(`docs/operations/account-deletion.md`).

## Consequences

- Audit trail is preserved; a compromised or careless client cannot wipe books.
- Account-deletion requests need manual operator work.
- Storage grows forever; acceptable at current scale.
