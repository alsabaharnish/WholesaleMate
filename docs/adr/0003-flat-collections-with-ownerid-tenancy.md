# 0003. Flat top-level collections with `ownerId` tenancy

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

Tenant data could be nested (`businesses/{uid}/customers/...`) or flat with an
owner field. The controller needs cross-tenant queries; wholesalers need
queries across all their stores.

## Decision

Use top-level collections (`stores`, `customers`, `storeCustomers`,
`transactions`, `storeRequests`) where every document carries an immutable
`ownerId` equal to the wholesaler's UID. Rules require `ownerId == request.auth.uid`
for wholesaler access. The wholesaler's UID is also their `businesses` document
id and `businessId`.

## Consequences

- One simple, testable isolation rule; easy controller and cross-store queries.
- Every query **must** filter on `ownerId`, otherwise the rules reject it.
- `ownerId` must never be editable (enforced by rules).
