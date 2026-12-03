# 0012. Open sign-up; store approval is the gate

- **Status:** Accepted
- **Date:** 2026-12-03
- **Supersedes:** [0006](0006-invitation-only-onboarding.md)

## Context

Under [0006](0006-invitation-only-onboarding.md) nobody could use the app
without a controller invitation. Someone who found WholesaleMate on Google Play
could install it but do nothing, and every new wholesaler waited on a
controller twice: for the invitation, then for activation.

The controller's real check was already a second one. Every ledger write needs
a store the wholesaler owns with status `active` (`ownsWritableStore`), and
only a controller creates stores, by approving a `storeRequests` entry. An
account without an approved store can record nothing.

## Decision

- **Anyone may sign up.** After verifying the email, a person with no waiting
  invitation gives a business name, their name and a phone number. The client
  creates `users/{uid}` and `businesses/{uid}` in one batch, both `active`,
  with `createdBy` set to their own UID.
- **Invitations still work.** A waiting `wholesalerInvites/{email}` must be
  claimed rather than bypassed; the claim copies the controller's details and
  now also starts `active`. Rules still accept `pending` from older builds.
- **Store approval is the gate.** A new account has no store, so the
  workspace shows "request a store" and nothing else until a controller
  approves one.
- **One pending store request per wholesaler.** `storeRequestSlots/{uid}`
  names the latest request. A new request must move the slot onto itself in
  the same batch, and the slot moves only once its request is approved or
  rejected. This keeps one account from flooding the review queue.

## Consequences

- Store reviewers and new users can sign up without contacting Impact Sol.
- Controllers review stores, not accounts. They can still suspend any account.
- Anyone can create Auth users and empty profiles, which costs Firebase quota.
  Abuse is limited to one profile, one business and one pending request per
  verified email. Firebase App Check is the next step if sign-up spam appears.
- A wholesaler can still create a customer document directly through the API
  before any store exists; it is unreachable from the app (customers are only
  listed through store links, which need an active store) and owner-only.
- **The rules must be deployed before this client ships**: deployed rules
  from before this change refuse both uninvited sign-up and store requests
  that write a slot.
