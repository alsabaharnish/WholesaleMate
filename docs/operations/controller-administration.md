# Controller administration

Runbook for operating the WholesaleMate service. Everything except creating or
removing a controller is done in the app's **Control Center**.

## Create a controller (one-time, trusted administrator)

Controllers cannot be created through the app; the rules forbid it. Use the
Firebase console for project `wholesalemate-24327`.

1. **Authentication → Users → Add user.** Use a real Impact Sol mailbox you
   control (not a bare username: usernames map to `@wholesalemate.app`, a domain
   we do not control — see [security model](../security/security-model.md#known-risks-and-open-items)).
2. Copy the new user's **UID**.
3. **Firestore → Start collection `users` → document id = that UID**, with exactly these fields:

| Field | Type | Value |
| --- | --- | --- |
| `email` | string | the controller's email |
| `displayName` | string | e.g. `System Controller` |
| `role` | string | `controller` |
| `active` | boolean | `true` |
| `status` | string | `active` |
| `businessId` | string | *(empty string)* |
| `createdAt` | timestamp | now |
| `updatedAt` | timestamp | now |

4. Sign in to the app with that account. It should open the **Control Center**.
5. Record who holds controller access (name, email, date) in the team's access register.

Keep **at least two** controllers so the service stays operable if one account is lost.

## Routine tasks (in the Control Center)

| Task | Steps | Notes |
| --- | --- | --- |
| Invite a wholesaler | **Invite wholesaler** → business name, owner name, login email, phone | Optional: anyone can sign up without one. Share the app link. They choose **Create account** with the invited email, set a password and verify it; the account opens with your details. |
| Activate a wholesaler | Find the `pending` business → **Activate account** | Only accounts created before open sign-up are pending. New accounts start active with no store; check who they are when approving their first store request. |
| Suspend / reactivate | Business card menu → **Suspend** / **Reactivate** | Suspension blocks all access at the rules level immediately, even with a still-valid token. |
| Edit business profile | Business card menu → **Edit profile** | Login email cannot be changed on the Spark plan. |
| Password reset | Business card menu → **Send password reset** | Sends Firebase's reset email. Controllers can never see or set a password. |
| Cancel an invitation | Invite card → **Cancel invitation** | A cancelled invite can be re-issued. |
| Approve a store | Store requests → **Approve store** | Creates the store and marks the request in one batch. |
| Reject a store | Store requests → **Reject request**, with an optional reason | The wholesaler sees the reason. |
| Suspend a store | Store → change status | Stays readable (dues stay visible); no new entries; excluded from combined totals. |

## Remove a controller

1. Make sure another active controller exists.
2. In Firestore set `users/{uid}`: `active = false`, `status = suspended`.
3. In Authentication, disable the user (and delete it if no audit need remains).
4. Update the access register.

## Account deletion requests

Follow [account deletion](account-deletion.md). Requests arrive at
`connect@impact-sol.com`; this mailbox must be monitored.
