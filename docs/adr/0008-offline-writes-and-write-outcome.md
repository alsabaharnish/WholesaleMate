# 0008. Offline writes reported as synced or pending

- **Status:** Accepted (recorded retroactively)
- **Date:** 2026-12-01

## Context

Wholesalers often have poor connectivity. Firestore's mobile cache applies a
write locally at once, but the write's future only completes when the server
commits it, so awaiting it offline hangs and the UI either says nothing or
falsely says "saved".

## Decision

Every write goes through `acknowledgeWrite()`, which waits up to `ackTimeout`
(8 s) and returns `WriteOutcome.synced` or `WriteOutcome.pending`. The UI says
"saved" or "saved on this device, will sync". If the server later rejects a
pending write, the service reports it through `lateWriteErrors`.

## Consequences

- Honest feedback offline; no hanging dialogs.
- Every new write method must return `WriteOutcome` and be tested on both paths.
- Web has no persistent cache by default, so a queued web write is lost if the tab closes before it syncs.
