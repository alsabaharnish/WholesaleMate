# Incident response

For anything that stops wholesalers from working, risks their data, or exposes
it. Keep it simple: one person leads, everything gets written down.

## Severity

| Level | Examples | Response |
| --- | --- | --- |
| **SEV-1** | Data exposed across tenants; data lost or corrupted; signing key or service-account key leaked; app unusable for all users | Start immediately, any hour |
| **SEV-2** | A major feature broken for many users (sign-in, saving entries); Firestore quota exhausted | Same working day |
| **SEV-3** | Minor bug, single user, workaround exists | Normal backlog |

## First 30 minutes

1. **Declare.** Name an incident lead. Open an issue titled `INCIDENT: <summary>` (private repo) and keep a timestamped log in it.
2. **Contain.** Pick what fits:
   - Bad web release → roll back Hosting (Firebase console → Hosting → release history).
   - Bad rules → redeploy `firestore.rules` from the last release tag: `git checkout vX.Y.Z -- firestore.rules && firebase deploy --only firestore:rules`.
   - Bad Android release → **halt the staged rollout** in Play Console.
   - Compromised account → suspend it in the Control Center (or set `users/{uid}.active=false`), disable it in Authentication, revoke refresh tokens.
   - Leaked GitHub/Firebase service-account key → delete the key in Google Cloud IAM, create a new one, update the GitHub secret.
   - Leaked upload key → request an upload-key reset in Play Console.
   - Quota exhausted → check Firestore usage for a runaway tenant; suspend it; consider enabling App Check enforcement.
3. **Assess.** Which tenants, which data, since when. Crashlytics, Firestore usage graphs and Cloud Audit Logs are the main sources.

## Communicate

- Affected wholesalers: a short, factual message from `connect@impact-sol.com` — what happened, what they should do, when you will update them.
- Personal-data breach: decide with the business owner whether regulators or affected people must be notified under applicable law, and how fast. Do not delay containment for this.

## Close

1. Confirm the fix in production.
2. Within 5 working days write a blameless postmortem in `docs/operations/postmortems/YYYY-MM-DD-title.md`: timeline, impact, root cause, what went well, action items with owners.
3. Turn action items into issues. Add a regression test for the cause.
