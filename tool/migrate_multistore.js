#!/usr/bin/env node
'use strict';

/**
 * Migrates WholesaleMate from one-store-per-wholesaler to the multi-store model.
 *
 * Before: a wholesaler *is* a business. `customers` and `transactions` are
 * scoped by `ownerId` alone, and each customer carries its own openingBalance.
 *
 * After: the wholesaler is an umbrella that owns one or more `stores`. Every
 * transaction names the store whose ledger it belongs to, and the money side of
 * a customer moves to a per-store `storeCustomers` account, leaving `customers`
 * as a shared identity.
 *
 * What it does, per wholesaler:
 *   1. Creates `stores/{ownerId}` named after the business. The store id
 *      deliberately reuses the wholesaler uid so the mapping stays obvious and
 *      re-running the script is a no-op.
 *   2. Backfills `storeId` on every transaction.
 *   3. Creates `storeCustomers/{ownerId}_{customerId}` carrying the legacy
 *      openingBalance, notes and active flag.
 *   4. Removes `openingBalance` from the customer document.
 *
 * The script is idempotent: every step checks whether it has already been done,
 * so it is safe to re-run after an interruption.
 *
 * Usage:
 *   cd tool && npm install
 *   gcloud auth application-default login      # once, no key file to leak
 *   node migrate_multistore.js --project wholesalemate-24327
 *
 * That is a DRY RUN: it reads everything, prints exactly what would change and
 * writes nothing. Add --commit once the plan looks right.
 *
 * A downloaded service-account key works too, via
 * GOOGLE_APPLICATION_CREDENTIALS=/real/path/to/key.json, but the gcloud route
 * above avoids putting a long-lived secret on disk.
 *
 * ORDER MATTERS. Run these in exactly this sequence:
 *
 *   1. node migrate_multistore.js --commit
 *      Creates stores, stamps storeId, creates store accounts. Purely
 *      additive: the old app ignores all of it and keeps working off
 *      openingBalance, so nothing breaks while you prepare the rest.
 *   2. firebase deploy --only firestore:rules
 *      MUST come before the new build. The old rules have no match block for
 *      `stores` or `storeCustomers`, so they fall through to the catch-all
 *      deny — a new build deployed first cannot read either collection and
 *      every wholesaler sees the workspace error screen.
 *   3. Deploy the Flutter build that understands stores.
 *   4. node migrate_multistore.js --commit --strip-legacy-balances
 *      Removes the now-unused openingBalance from every customer.
 *
 * The two constraints pull in opposite directions, which is what makes the
 * order subtle:
 *   - The new build needs the new rules to READ stores and storeCustomers.
 *   - The new rules reject a customer UPDATE while the document still carries
 *     openingBalance, because isValidCustomer uses hasOnly.
 * So between steps 2 and 4 editing a customer profile fails, while reads,
 * sales and payments all work. Keep that gap short; nothing else is affected,
 * and no one ever sees a wrong balance.
 */

const admin = require('firebase-admin');
const fs = require('fs');
const os = require('os');
const path = require('path');

const BATCH_LIMIT = 400; // Firestore allows 500 writes; leave headroom.

const CREDENTIAL_HELP = `
No usable Google credentials were found.

The simplest fix, which stores no long-lived secret on disk:

  gcloud auth application-default login
  gcloud auth application-default set-quota-project wholesalemate-24327

Alternatively, download a service-account key from the Firebase console
(Project settings > Service accounts > Generate new private key) and point
GOOGLE_APPLICATION_CREDENTIALS at its real path. Keep the file out of git.
`;

/**
 * Fails early and legibly on the two common credential mistakes: pointing
 * GOOGLE_APPLICATION_CREDENTIALS at a path that does not exist (including
 * leaving the documentation placeholder in place), and having no credentials
 * configured at all. Without this the SDK throws a deep ENOENT stack trace from
 * inside google-auth-library.
 */
function checkCredentials() {
  const keyPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
  if (keyPath) {
    if (!fs.existsSync(keyPath)) {
      console.error(
        `GOOGLE_APPLICATION_CREDENTIALS points at "${keyPath}", which does ` +
          'not exist.\n' +
          (keyPath.includes('/path/to/')
            ? '\nThat looks like the placeholder from the usage example ' +
              'rather than a real key file.\n'
            : '') +
          CREDENTIAL_HELP
      );
      process.exit(1);
    }
    return;
  }

  const adc = path.join(
    os.homedir(),
    '.config',
    'gcloud',
    'application_default_credentials.json'
  );
  // GCE/Cloud Shell supply credentials through the metadata server, so only
  // treat a missing ADC file as fatal when nothing else could provide them.
  if (!fs.existsSync(adc) && !process.env.GOOGLE_CLOUD_PROJECT) {
    console.error(CREDENTIAL_HELP);
    process.exit(1);
  }
}

function parseArgs(argv) {
  const args = {
    commit: false,
    project: undefined,
    stripLegacy: false,
    recoverStranded: false,
    purgeStranded: false,
  };
  for (let i = 2; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--commit') args.commit = true;
    else if (arg === '--dry-run') args.commit = false;
    else if (arg === '--strip-legacy-balances') args.stripLegacy = true;
    else if (arg === '--recover-stranded') args.recoverStranded = true;
    else if (arg === '--purge-stranded') args.purgeStranded = true;
    else if (arg === '--project') args.project = argv[++i];
    else if (arg.startsWith('--project=')) args.project = arg.slice(10);
    else {
      console.error(`Unknown argument: ${arg}`);
      process.exit(1);
    }
  }
  return args;
}

/**
 * Collects writes and flushes them in batches, or counts them in a dry run.
 */
class Writer {
  constructor(db, commit) {
    this.db = db;
    this.commit = commit;
    this.batch = commit ? db.batch() : null;
    this.pending = 0;
    this.total = 0;
  }

  async _add(apply) {
    this.total += 1;
    if (!this.commit) return;
    apply(this.batch);
    this.pending += 1;
    if (this.pending >= BATCH_LIMIT) await this.flush();
  }

  set(ref, data) {
    return this._add((batch) => batch.set(ref, data));
  }

  update(ref, data) {
    return this._add((batch) => batch.update(ref, data));
  }

  delete(ref) {
    return this._add((batch) => batch.delete(ref));
  }

  async flush() {
    if (!this.commit || this.pending === 0) return;
    await this.batch.commit();
    this.batch = this.db.batch();
    this.pending = 0;
  }
}

/**
 * Fields the new rules require. A legacy row that fails these would be readable
 * but no longer editable in the app, so they are reported rather than silently
 * migrated.
 */
function customerRuleProblems(data) {
  const problems = [];
  const location = data.location || '';
  const phone = data.phone || '';
  if (!data.ownerId) problems.push('missing ownerId');
  if (location.length < 1) problems.push('empty location');
  if (phone.length < 10) problems.push(`phone too short ("${phone}")`);
  return problems;
}

async function main() {
  const args = parseArgs(process.argv);
  checkCredentials();
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
    projectId: args.project,
  });
  const db = admin.firestore();
  const writer = new Writer(db, args.commit);
  const now = admin.firestore.FieldValue.serverTimestamp();
  let purgedDocs = 0;
  const purgedOwners = new Set();

  console.log(
    args.commit
      ? '=== COMMIT: this run will modify Firestore ==='
      : '=== DRY RUN: nothing will be written (add --commit to apply) ==='
  );
  console.log(`project: ${args.project || '(from credentials)'}\n`);

  const [businesses, customers, transactions, stores, links] =
    await Promise.all([
      db.collection('businesses').get(),
      db.collection('customers').get(),
      db.collection('transactions').get(),
      db.collection('stores').get(),
      db.collection('storeCustomers').get(),
    ]);

  const existingStoreIds = new Set(stores.docs.map((doc) => doc.id));
  const existingLinkIds = new Set(links.docs.map((doc) => doc.id));

  console.log(
    `read: ${businesses.size} businesses, ${customers.size} customers, ` +
      `${transactions.size} transactions ` +
      `(${stores.size} stores and ${links.size} links already exist)\n`
  );

  // Owners that hold data but have no business document — typically an account
  // deleted from Authentication without its data being cleaned up. Nobody can
  // sign in as them, so this data is already unreachable, but a store account
  // pointing at a store that was never created would be a dangling reference.
  const businessIds = new Set(businesses.docs.map((doc) => doc.id));
  const strandedOwners = new Map();
  for (const doc of customers.docs) {
    const ownerId = doc.data().ownerId;
    if (!ownerId || businessIds.has(ownerId)) continue;
    const entry = strandedOwners.get(ownerId) || { customers: [], entries: 0 };
    entry.customers.push(`${doc.id} "${doc.data().shopName || '?'}"`);
    strandedOwners.set(ownerId, entry);
  }
  for (const doc of transactions.docs) {
    const ownerId = doc.data().ownerId;
    if (!ownerId || businessIds.has(ownerId)) continue;
    const entry = strandedOwners.get(ownerId) || { customers: [], entries: 0 };
    entry.entries += 1;
    strandedOwners.set(ownerId, entry);
  }

  // Optional: permanently remove data belonging to owners who no longer exist.
  //
  // Everything is written to a local JSON backup first, so this is recoverable
  // even though Firestore deletes are not. Only owners with no business
  // document are ever touched; a real wholesaler's records can never match.
  if (args.purgeStranded && strandedOwners.size > 0) {
    const doomedCustomers = customers.docs.filter((doc) =>
      strandedOwners.has(doc.data().ownerId)
    );
    const doomedTransactions = transactions.docs.filter((doc) =>
      strandedOwners.has(doc.data().ownerId)
    );
    const doomedLinks = links.docs.filter((doc) =>
      strandedOwners.has(doc.data().ownerId)
    );

    const backup = {
      purgedAt: new Date().toISOString(),
      project: args.project || null,
      reason: 'Owner id has no businesses document; account unreachable.',
      owners: [...strandedOwners.keys()],
      customers: doomedCustomers.map((d) => ({ id: d.id, data: d.data() })),
      transactions: doomedTransactions.map((d) => ({ id: d.id, data: d.data() })),
      storeCustomers: doomedLinks.map((d) => ({ id: d.id, data: d.data() })),
    };
    const backupPath = path.join(
      __dirname,
      `backup-stranded-${Date.now()}.json`
    );

    console.log('\n--- purge of stranded data ---');
    for (const doc of doomedCustomers) {
      console.log(`  customer       - ${doc.id}  "${doc.data().shopName}"`);
    }
    for (const doc of doomedTransactions) {
      const t = doc.data();
      console.log(`  transaction    - ${doc.id}  ${t.type} ${t.amount}`);
    }
    for (const doc of doomedLinks) {
      console.log(`  store account  - ${doc.id}`);
    }

    if (args.commit) {
      fs.writeFileSync(backupPath, JSON.stringify(backup, null, 2));
      console.log(`\n  backup written: ${backupPath}`);
      for (const doc of [
        ...doomedTransactions,
        ...doomedLinks,
        ...doomedCustomers,
      ]) {
        await writer.delete(doc.ref);
      }
      purgedDocs =
        doomedCustomers.length + doomedTransactions.length + doomedLinks.length;
    } else {
      console.log(`\n  backup would be written to: ${backupPath}`);
      purgedDocs =
        doomedCustomers.length + doomedTransactions.length + doomedLinks.length;
    }
    // Purged owners must not then be given a placeholder store, nor have their
    // just-deleted customers stamped or re-linked by the steps below.
    for (const ownerId of strandedOwners.keys()) purgedOwners.add(ownerId);
    strandedOwners.clear();
  }

  // 1. One default store per wholesaler.
  let storesCreated = 0;
  let strandedRecovered = 0;
  if (args.recoverStranded) {
    for (const [ownerId, info] of strandedOwners) {
      if (existingStoreIds.has(ownerId)) continue;
      await writer.set(db.collection('stores').doc(ownerId), {
        ownerId,
        // Named so it is obvious in the console that this store has no owner
        // who can sign in, rather than inventing a plausible business name.
        storeName: `Unlinked account ${ownerId.slice(0, 8)}`,
        ownerName: 'Unknown',
        location: '',
        phone: '',
        notes:
          'Created by the multi-store migration for data whose wholesaler ' +
          'account no longer exists. Nobody can sign in to this store.',
        status: 'suspended',
        createdBy: '',
        approvedBy: '',
        createdAt: now,
        updatedAt: now,
      });
      existingStoreIds.add(ownerId);
      strandedRecovered += 1;
      console.log(
        `store  + ${ownerId}  "Unlinked account" ` +
          `(${info.customers.length} customer(s), ${info.entries} entries)`
      );
    }
  }

  for (const doc of businesses.docs) {
    if (existingStoreIds.has(doc.id)) continue;
    const business = doc.data();
    const name = business.businessName || 'Main store';
    await writer.set(db.collection('stores').doc(doc.id), {
      ownerId: doc.id,
      storeName: name,
      ownerName: business.ownerName || name,
      location: '',
      phone: business.phone || '',
      notes: '',
      // The umbrella's own status still gates sign-in, so every migrated store
      // starts active and suspension stays a deliberate, per-store decision.
      status: 'active',
      createdBy: business.createdBy || '',
      approvedBy: business.createdBy || '',
      createdAt: business.createdAt || now,
      updatedAt: now,
    });
    existingStoreIds.add(doc.id);
    storesCreated += 1;
    console.log(`store  + ${doc.id}  "${name}"`);
  }

  // 2. Every transaction names its store.
  let transactionsStamped = 0;
  const orphanTransactions = [];
  for (const doc of transactions.docs) {
    const data = doc.data();
    if (data.storeId) continue;
    if (purgedOwners.has(data.ownerId)) continue;
    if (!data.ownerId) {
      orphanTransactions.push(doc.id);
      continue;
    }
    await writer.update(doc.ref, { storeId: data.ownerId });
    transactionsStamped += 1;
  }

  // 3 and 4. Split each customer into a shared identity and a store account.
  let linksCreated = 0;
  let balancesPending = 0;
  let balancesStripped = 0;
  const problemCustomers = [];
  for (const doc of customers.docs) {
    const data = doc.data();
    if (purgedOwners.has(data.ownerId)) continue;
    const problems = customerRuleProblems(data);
    if (problems.length > 0) {
      problemCustomers.push(`${doc.id}: ${problems.join(', ')}`);
    }
    if (!data.ownerId) continue;

    const storeId = data.ownerId;
    const linkId = `${storeId}_${doc.id}`;
    if (!existingLinkIds.has(linkId)) {
      await writer.set(db.collection('storeCustomers').doc(linkId), {
        ownerId: data.ownerId,
        storeId,
        customerId: doc.id,
        openingBalance:
          typeof data.openingBalance === 'number' ? data.openingBalance : 0,
        // Legacy notes describe the shop itself, so they stay on the shared
        // identity; this store-specific field starts empty.
        notes: '',
        active: data.active !== false,
        createdAt: data.createdAt || now,
        updatedAt: now,
      });
      existingLinkIds.add(linkId);
      linksCreated += 1;
    }

    // Held back until --strip-legacy-balances so the currently deployed app,
    // which still reads this field, keeps reporting correct dues until it has
    // been replaced.
    if (Object.prototype.hasOwnProperty.call(data, 'openingBalance')) {
      balancesPending += 1;
      if (args.stripLegacy) {
        await writer.update(doc.ref, {
          openingBalance: admin.firestore.FieldValue.delete(),
        });
        balancesStripped += 1;
      }
    }
  }

  await writer.flush();

  console.log('\n--- plan ---');
  console.log(`stores to create:            ${storesCreated}`);
  if (args.recoverStranded) {
    console.log(`placeholder stores:          ${strandedRecovered}`);
  }
  console.log(`transactions to stamp:       ${transactionsStamped}`);
  console.log(`store accounts to create:    ${linksCreated}`);
  console.log(
    args.stripLegacy
      ? `legacy openingBalance to strip: ${balancesStripped}`
      : `legacy openingBalance kept:  ${balancesPending} ` +
          '(step 3 removes these)'
  );
  if (purgedDocs > 0) {
    console.log(`stranded documents purged:   ${purgedDocs}`);
  }
  console.log(`total writes:                ${writer.total}`);

  if (strandedOwners.size > 0) {
    console.log(
      `\n${args.recoverStranded ? 'RECOVERED' : 'WARNING'}: ` +
        `${strandedOwners.size} owner id(s) hold data but have no business ` +
        'document, so no one can sign in to reach them.'
    );
    for (const [ownerId, info] of strandedOwners) {
      console.log(
        `  ${ownerId}  ${info.customers.length} customer(s), ` +
          `${info.entries} entr(ies)`
      );
      for (const line of info.customers) console.log(`      ${line}`);
    }
    if (!args.recoverStranded) {
      console.log(
        '  Their store accounts now reference a store that does not exist. ' +
          'Re-run with --recover-stranded to create a suspended placeholder ' +
          'store so nothing dangles and the data stays recoverable.'
      );
    }
  }

  if (orphanTransactions.length > 0) {
    console.log(
      `\nWARNING: ${orphanTransactions.length} transaction(s) have no ownerId ` +
        'and were skipped. They cannot be assigned to a store:'
    );
    for (const id of orphanTransactions.slice(0, 20)) console.log(`  ${id}`);
    if (orphanTransactions.length > 20) console.log('  ...');
  }

  if (problemCustomers.length > 0) {
    console.log(
      `\nWARNING: ${problemCustomers.length} customer(s) do not satisfy the ` +
        'new validation rules. They will still be readable, but the app will ' +
        'refuse to save an edit until these fields are corrected:'
    );
    for (const line of problemCustomers.slice(0, 20)) console.log(`  ${line}`);
    if (problemCustomers.length > 20) console.log('  ...');
  }

  if (!args.commit) {
    console.log('\nDry run complete. Re-run with --commit to apply.');
  } else if (!args.stripLegacy) {
    // Must match the ORDER MATTERS steps in the header: rules before the
    // build, or every wholesaler on the new build loses access to stores.
    console.log(
      '\nStep 1 done. Both the old and the new app read correct dues right ' +
        'now.\nNext: deploy firestore.rules (step 2), then the Flutter ' +
        'build (step 3), then re-run with --strip-legacy-balances (step 4).'
    );
  } else {
    console.log(
      '\nStep 4 done. Customer profiles can be edited again; the migration ' +
        'is complete.'
    );
  }
}

main().catch((error) => {
  console.error('\nMigration failed:', error);
  process.exit(1);
});
