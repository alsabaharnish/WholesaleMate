# 0004. Multi-store: shared customer identity, per-store accounts

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

Wholesalers often run several stores (Khan Glass, Khan Cosmetics) that sell to
the same retailers. Each store keeps its own books; a retailer's debt to one
store must never offset its debt to another.

## Decision

- `customers` hold identity only (name, phone, NID) and no money.
- `storeCustomers/{storeId}_{customerId}` is the account at one store, holding
  the opening balance, notes and active flag. The id is derived from its
  fields, so double-linking is impossible and membership is one `exists()`.
- Every transaction carries an immutable `storeId`.
- Stores are created only by a controller approving a `storeRequests` entry.

## Consequences

- Money never mixes between stores; combined views add them up explicitly.
- Required a one-off migration (`tool/migrate_multistore.js`).
- Rules need several lookups per write; batches are chunked to stay within limits.
