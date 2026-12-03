# Account deletion operations

The in-app and public deletion paths send requests to `connect@impact-sol.com`. The operator must monitor this mailbox before publishing the app. The code does not automatically erase Firebase data. Do not deploy these pages until the operator can complete this procedure.

1. Verify ownership using the account's existing verified email address. If the sender differs, complete ownership verification through the registered address before deleting anything. Never request a password or an NID image.
2. Identify the Firebase Auth UID and corresponding `users/{uid}` record. Confirm that the request is for that specific account. For controller accounts, establish a replacement administrator before removing the account, so the service remains operable.
3. Identify any legally required retention with the operator. Explain precisely which records must remain, why, and the retention period. Do not retain entire customer profiles merely because a particular financial entry needs retention. Apply an actual retention schedule; do not promise a universal period without verifying it.
4. For every account role, set `users/{uid}.active` to `false` and `status` to `suspended`. For a wholesaler, also suspend `businesses/{uid}`. The profile change blocks rule-protected access even while an existing Auth ID token has not yet expired. Disable the Firebase Auth account and revoke its refresh tokens using trusted administration. Suspension is an intermediate protection, not completion.
5. Using the Firebase Console or a trusted Admin SDK session, find the account's documents in each collection below. Confirm `ownerId` matches the target UID on every tenant record. Client rules intentionally prohibit deleting ledger history, so this operation requires trusted administration.

| Collection | Account scope |
| --- | --- |
| `transactions` | `ownerId == uid` |
| `storeCustomers` | `ownerId == uid` |
| `customers` | `ownerId == uid` |
| `storeRequests` | `ownerId == uid` |
| `storeRequestSlots` | document ID `uid` |
| `stores` | `ownerId == uid` |
| `businesses` | document ID `uid` |
| `users` | document ID `uid` |
| `admins` | legacy bootstrap marker with document ID `uid`, if present |
| `wholesalerInvites` | Account email document and any invite whose `claimedBy == uid` |

6. Delete these account-scoped records, subject only to the disclosed necessary retention. Remove any residual personal information in support attachments, exports, migration backups and other operator-managed copies according to the same retention decision. Check other collections if the app schema has changed since this procedure was written. Never delete data belonging to another business.
7. Delete the Firebase Auth user. A login deletion alone leaves business and customer data behind. If a partial failure occurs, keep the account disabled and finish the remaining steps; do not report completion yet.
8. Re-query every collection above and confirm that no undisclosed account data remains. Confirm Firebase Auth no longer contains the UID. If project-level backups or point-in-time recovery are enabled, account for their actual expiry and prevent deleted data from being restored into service.
9. Confirm completion to the verified requester, identifying any retained records and their expiry. Record minimal evidence of handling the request, apply the support-record retention schedule and remove unnecessary request contents. The requester may clear app storage or uninstall to remove its device-local cache; a remote deletion cannot guarantee immediate erasure from an offline device.

Before Play submission, rehearse the entire process against an isolated test project with synthetic tenant data. Confirm another tenant's records are unaffected. No production data was deleted as part of this release preparation.
