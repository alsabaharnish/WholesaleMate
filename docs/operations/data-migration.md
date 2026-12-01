# Data migration

Rules for changing data that already exists in production. Migrations bypass
security rules, so they are the riskiest thing we run.

## Principles

1. **Additive first.** Add new fields or collections the old client ignores,
   then deploy rules, then the new client, then remove legacy fields.
2. **Dry run by default.** Scripts print exactly what they would change and
   write nothing unless given `--commit`.
3. **Idempotent.** Safe to re-run after an interruption.
4. **Verify money.** A read-only verifier must prove no balance moved.
5. **No long-lived keys.** Use `gcloud auth application-default login`; never
   commit or keep a service-account JSON in the repo.
6. **Backups contain real customer data.** Any export (`tool/backup-*.json`)
   is encrypted, kept outside the repo folder, and deleted after verification.

## Running a script

```bash
cd tool
npm ci
npm run login            # gcloud ADC + quota project
npm run migrate:dry-run  # review the plan
npm run migrate:commit   # only when the plan is right
npm run verify           # must report zero balance changes
```

## Existing migration: single store → multi-store

`tool/migrate_multistore.js` (with `tool/verify_migration.js`) converted the
original one-store-per-wholesaler data into stores, store-customer accounts and
`storeId` on every transaction ([ADR-0004](../adr/0004-multi-store-shared-customer-identity.md)).
The required order is in the script header:

1. `migrate:commit` — additive
2. `firebase deploy --only firestore:rules` — before the new build
3. deploy the client that understands stores
4. `migrate:strip-legacy` — remove `openingBalance` from customers

Between steps 2 and 4 customer profile edits fail by design; keep that window short.

## Writing a new migration

- Copy the structure of `migrate_multistore.js`: header explaining purpose,
  order and rollback; `--project` and `--commit` flags; per-step "already done?" checks.
- Add a verifier.
- Rehearse against a copy of the data in a non-production project first.
- Record the run (date, operator, counts, verifier output) in the release PR.
