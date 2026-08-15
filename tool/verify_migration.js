'use strict';
// Read-only. Recomputes every customer's due under the OLD model and the NEW
// model and asserts they agree. If a single balance moved, the migration
// changed someone's money and must be corrected before going further.
const admin = require('firebase-admin');

const signed = (t) => (t.type === 'payment' ? -t.amount : t.amount);

async function main() {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
    projectId: 'wholesalemate-24327',
  });
  const db = admin.firestore();

  const [businesses, customers, transactions, stores, links] =
    await Promise.all([
      db.collection('businesses').get(),
      db.collection('customers').get(),
      db.collection('transactions').get(),
      db.collection('stores').get(),
      db.collection('storeCustomers').get(),
    ]);

  const txs = transactions.docs
    .map((d) => d.data())
    .filter((t) => typeof t.amount === 'number');
  const storeById = new Map(stores.docs.map((d) => [d.id, d.data()]));
  const businessName = new Map(
    businesses.docs.map((d) => [d.id, d.data().businessName])
  );

  console.log('=== structure ===');
  console.log(`businesses: ${businesses.size}   stores: ${stores.size}`);
  console.log(`customers:  ${customers.size}   store accounts: ${links.size}`);
  const unstamped = txs.filter((t) => !t.storeId).length;
  console.log(`transactions with an amount: ${txs.length}   missing storeId: ${unstamped}`);

  // Every store must belong to a real wholesaler.
  //
  // The migration created one store per business at `stores/{ownerId}`, but an
  // approved store request creates `stores/{autoId}`. The id therefore says
  // nothing about ownership — only `ownerId` does — and a suspended store is a
  // legitimate state rather than a fault.
  let structureProblems = 0;
  for (const doc of stores.docs) {
    const s = doc.data();
    const issues = [];
    if (!s.ownerId) issues.push('missing ownerId');
    else if (!businessName.has(s.ownerId)) {
      issues.push(`ownerId ${s.ownerId} has no business document`);
    }
    if (!['active', 'suspended', 'pending'].includes(s.status)) {
      issues.push(`unknown status "${s.status}"`);
    }
    if (!s.storeName) issues.push('empty storeName');
    if (issues.length) {
      structureProblems += 1;
      console.log(`  STORE PROBLEM ${doc.id}: ${issues.join(', ')}`);
    }
  }

  // Every link must be internally consistent and stay inside one tenant.
  const customerById = new Map(customers.docs.map((d) => [d.id, d.data()]));
  for (const doc of links.docs) {
    const l = doc.data();
    const store = storeById.get(l.storeId);
    const customer = customerById.get(l.customerId);
    const issues = [];
    if (doc.id !== `${l.storeId}_${l.customerId}`) issues.push('id mismatch');
    if (!store) issues.push('store missing');
    if (!customer) issues.push('customer missing');
    // The link, its store and its customer must all belong to the same
    // wholesaler. Anything else would be a cross-tenant leak.
    if (store && store.ownerId !== l.ownerId) {
      issues.push(`ownerId ${l.ownerId} != store owner ${store.ownerId}`);
    }
    if (customer && customer.ownerId !== l.ownerId) {
      issues.push(`ownerId ${l.ownerId} != customer owner ${customer.ownerId}`);
    }
    if (issues.length) {
      structureProblems += 1;
      console.log(`  LINK PROBLEM ${doc.id}: ${issues.join(', ')}`);
    }
  }

  // Every entry must sit in a store owned by the same wholesaler, and against
  // a customer who actually holds an account there.
  const linkIds = new Set(links.docs.map((d) => d.id));
  for (const doc of transactions.docs) {
    const t = doc.data();
    if (typeof t.amount !== 'number') continue;
    const store = storeById.get(t.storeId);
    const issues = [];
    if (!store) issues.push(`store ${t.storeId} missing`);
    else if (store.ownerId !== t.ownerId) {
      issues.push(`ownerId ${t.ownerId} != store owner ${store.ownerId}`);
    }
    if (!linkIds.has(`${t.storeId}_${t.customerId}`)) {
      issues.push('no store account for this customer');
    }
    if (issues.length) {
      structureProblems += 1;
      console.log(`  ENTRY PROBLEM ${doc.id}: ${issues.join(', ')}`);
    }
  }
  console.log(`structure problems: ${structureProblems}`);

  // Once --strip-legacy-balances has run, no customer carries openingBalance
  // any more, so there is no "old model" left to compare against. Reporting
  // that as a mismatch would be a false alarm, so the comparison is only
  // attempted while the legacy field is still present somewhere.
  const legacyCustomers = customers.docs.filter((d) =>
    Object.prototype.hasOwnProperty.call(d.data(), 'openingBalance')
  ).length;
  const canCompare = legacyCustomers > 0;

  console.log(
    canCompare
      ? `\n=== balances: old model vs new model (${legacyCustomers} customer(s) still carry openingBalance) ===`
      : '\n=== balances: new model only ===\n' +
          'openingBalance has been stripped, so there is nothing to compare ' +
          'against. Checking the store-scoped ledger on its own.'
  );
  let mismatches = 0;
  let checked = 0;
  let grandOld = 0;
  let grandNew = 0;

  for (const doc of customers.docs) {
    const c = doc.data();
    // OLD: customer opening balance + every entry for this customer.
    const oldBalance =
      (typeof c.openingBalance === 'number' ? c.openingBalance : 0) +
      txs
        .filter((t) => t.customerId === doc.id)
        .reduce((sum, t) => sum + signed(t), 0);

    // NEW: sum over this customer's store accounts, each scoped to its store.
    const myLinks = links.docs
      .map((d) => d.data())
      .filter((l) => l.customerId === doc.id);
    const newBalance = myLinks.reduce((sum, l) => {
      const movement = txs
        .filter((t) => t.customerId === doc.id && t.storeId === l.storeId)
        .reduce((s, t) => s + signed(t), 0);
      return sum + (l.openingBalance || 0) + movement;
    }, 0);

    checked += 1;
    grandOld += Math.max(0, oldBalance);
    grandNew += Math.max(0, newBalance);

    const ok = !canCompare || Math.abs(oldBalance - newBalance) < 0.005;
    if (!ok) mismatches += 1;
    // A customer trading with several stores has several balances; name them
    // all rather than printing "?" for the interesting case.
    const storeLabel = myLinks
        .map((l) => {
          const s = storeById.get(l.storeId);
          return s ? s.storeName : `(missing ${l.storeId})`;
        })
        .join(' + ') || '(none)';
    const opening = myLinks.reduce((s, l) => s + (l.openingBalance || 0), 0);
    console.log(
      canCompare
        ? `${ok ? 'OK  ' : 'DIFF'} ${(c.shopName || doc.id).padEnd(24)} ` +
            `old=${oldBalance.toFixed(2).padStart(12)}  new=${newBalance.toFixed(2).padStart(12)}  ` +
            `accounts=${myLinks.length}  store="${storeLabel}"`
        : `     ${(c.shopName || doc.id).padEnd(24)} ` +
            `opening=${opening.toFixed(2).padStart(11)}  ` +
            `balance=${newBalance.toFixed(2).padStart(12)}  ` +
            `accounts=${myLinks.length}  store="${storeLabel}"`
    );
  }

  console.log(`\nchecked ${checked} customers, ${mismatches} mismatch(es)`);
  console.log(
    canCompare
      ? `total outstanding due  old=${grandOld.toFixed(2)}  new=${grandNew.toFixed(2)}`
      : `total outstanding due  ${grandNew.toFixed(2)}`
  );
  console.log(
    mismatches === 0 && structureProblems === 0 && unstamped === 0
      ? canCompare
        ? '\nPASS: every balance is unchanged and the structure is sound.'
        : '\nPASS: the store-scoped structure is sound.'
      : '\nFAIL: investigate before deploying.'
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
