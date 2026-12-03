# 0006. Invitation-only onboarding with controller approval

- **Status:** Superseded by [0012](0012-open-sign-up-with-store-approval.md) (recorded retroactively)
- **Date:** 2026-12-01

## Context

The service is offered to known businesses, not the public, and without a
server we cannot create accounts on someone's behalf.

## Decision

A controller creates `wholesalerInvites/{email}`. The wholesaler signs up with
that exact email, verifies it, and the client creates `users` and `businesses`
in **one batch that also marks the invite `registered`**; rules reject the batch
otherwise. The account starts `pending` and works only after a controller
activates it. Wholesalers must keep a verified email to use the ledger.

## Consequences

- Nobody can self-register without an invite, and nobody can claim someone else's invite.
- Play review needs reviewer credentials for an activated test account.
- Onboarding has a manual approval step by design.
