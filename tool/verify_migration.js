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

  // Every store must belong to a real business and be self-consistent.
  let structureProblems = 0;
  for (const doc of stores.docs) {
    const s = doc.data();
    const issues = [];
    if (s.ownerId !== doc.id) issues.push(`ownerId ${s.ownerId} != id`);
    if (!businessName.has(doc.id)) issues.push('no matching business');
    if (s.status !== 'active') issues.push(`status=${s.status}`);
    if (!s.storeName) issues.push('empty storeName');
    if (issues.length) {
      structureProblems += 1;
      console.log(`  STORE PROBLEM ${doc.id}: ${issues.join(', ')}`);
    }
  }

  // Every link id must equal storeId_customerId and point at real documents.
  const customerById = new Map(customers.docs.map((d) => [d.id, d.data()]));
  for (const doc of links.docs) {
    const l = doc.data();
    const issues = [];
    if (doc.id !== `${l.storeId}_${l.customerId}`) issues.push('id mismatch');
    if (!storeById.has(l.storeId)) issues.push('store missing');
    if (!customerById.has(l.customerId)) issues.push('customer missing');
    if (l.ownerId !== l.storeId) issues.push('ownerId != storeId');
    if (issues.length) {
      structureProblems += 1;
      console.log(`  LINK PROBLEM ${doc.id}: ${issues.join(', ')}`);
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
    const store = myLinks.length === 1 ? storeById.get(myLinks[0].storeId) : null;
    const opening = myLinks.reduce((s, l) => s + (l.openingBalance || 0), 0);
    console.log(
      canCompare
        ? `${ok ? 'OK  ' : 'DIFF'} ${(c.shopName || doc.id).padEnd(24)} ` +
            `old=${oldBalance.toFixed(2).padStart(12)}  new=${newBalance.toFixed(2).padStart(12)}  ` +
            `accounts=${myLinks.length}  store="${store ? store.storeName : '?'}"`
        : `     ${(c.shopName || doc.id).padEnd(24)} ` +
            `opening=${opening.toFixed(2).padStart(11)}  ` +
            `balance=${newBalance.toFixed(2).padStart(12)}  ` +
            `accounts=${myLinks.length}  store="${store ? store.storeName : '?'}"`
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
