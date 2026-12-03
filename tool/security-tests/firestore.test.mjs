import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  count,
  deleteDoc,
  doc,
  getDoc,
  getAggregateFromServer,
  getCountFromServer,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  sum,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

// This suite never uses a real Firebase project or live credentials.
const projectId = 'demo-wholesalemate';
const date = Timestamp.fromDate(new Date('2026-01-01T00:00:00Z'));
let env;

const profile = (uid, role = 'wholesaler', status = 'active') => ({
  email: `${uid}@example.com`, displayName: uid, role,
  active: status === 'active', status,
  businessId: role === 'wholesaler' ? uid : '', createdAt: date, updatedAt: date,
});
const store = (ownerId, status = 'active') => ({
  ownerId, storeName: 'Store', ownerName: 'Owner', location: 'Dhaka',
  phone: '01700000000', notes: '', status, createdBy: ownerId,
  approvedBy: 'controller', createdAt: date, updatedAt: date,
});
const customer = (ownerId) => ({
  ownerId, shopName: 'Retailer', ownerName: 'Retailer owner', location: 'Dhaka',
  phone: '01700000000', nid: '', bkashNumber: '', whatsappNumber: '',
  notes: '', active: true, createdAt: date, updatedAt: date,
});
const account = (ownerId = 'owner', storeId = 'store', customerId = 'customer') => ({
  ownerId, storeId, customerId, openingBalance: 12.34,
  notes: '', active: true, createdAt: date, updatedAt: date,
});
const transaction = (amount = 12.34) => ({
  ownerId: 'owner', storeId: 'store', customerId: 'customer', type: 'sell',
  description: 'Stock', amount, date, paymentMethod: '',
  createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
});
const business = (uid, status = 'active') => ({
  businessName: 'Wholesale business', ownerName: 'Owner', email: `${uid}@example.com`,
  phone: '01700000000', status, createdBy: 'controller', createdAt: date, updatedAt: date,
});
const invite = (email) => ({
  businessName: 'Invited business', ownerName: 'Invited owner', email,
  phone: '01700000000', status: 'invited', createdBy: 'controller', claimedBy: '',
  createdAt: date, updatedAt: date, registeredAt: null,
});
const owner = () => env.authenticatedContext('owner', {
  email: 'owner@example.com', email_verified: true,
}).firestore();
const controller = () => env.authenticatedContext('controller', {
  email: 'controller@example.com', email_verified: true,
}).firestore();

before(async () => {
  const host = process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8085';
  const [hostname, port] = host.split(':');
  if (hostname !== '127.0.0.1' && hostname !== 'localhost') {
    throw new Error('Security tests must run against a local emulator.');
  }
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: hostname, port: Number(port),
      rules: await readFile(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => { await env?.cleanup(); });

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const seed = writeBatch(db);
    seed.set(doc(db, 'users/owner'), profile('owner'));
    seed.set(doc(db, 'users/other'), profile('other'));
    seed.set(doc(db, 'users/controller'), profile('controller', 'controller'));
    seed.set(doc(db, 'businesses/owner'), business('owner'));
    seed.set(doc(db, 'stores/store'), store('owner'));
    seed.set(doc(db, 'stores/suspended'), store('owner', 'suspended'));
    seed.set(doc(db, 'stores/other-store'), store('other'));
    seed.set(doc(db, 'customers/customer'), customer('owner'));
    seed.set(doc(db, 'customers/other-customer'), customer('other'));
    seed.set(doc(db, 'storeCustomers/store_customer'), account());
    seed.set(doc(db, 'storeCustomers/suspended_customer'), account('owner', 'suspended'));
    await seed.commit();
  });
});

test('anonymous clients cannot read or write ledger data', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, 'customers/customer')));
  await assertFails(setDoc(doc(db, 'transactions/new'), transaction()));
});

test('owners can query their ledger but cannot read another tenant', async () => {
  const db = owner();
  await assertSucceeds(getDocs(query(collection(db, 'customers'), where('ownerId', '==', 'owner'))));
  await assertFails(getDoc(doc(db, 'customers/other-customer')));
  await assertFails(getDoc(doc(db, 'stores/other-store')));
  await assertFails(getDocs(collection(db, 'customers')));
});

test('controllers read one tenant\'s figures with owner-scoped fetches and aggregates', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const seed = writeBatch(db);
    const { createdAt, updatedAt, ...legacy } = transaction(100);
    seed.set(doc(db, 'transactions/sale'), { ...transaction(250.5), createdAt: date, updatedAt: date });
    // A legacy entry without createdAt still counts and sums.
    seed.set(doc(db, 'transactions/legacy'), legacy);
    seed.set(doc(db, 'transactions/payment'), {
      ...transaction(40.25), type: 'payment', createdAt: date, updatedAt: date,
    });
    seed.set(doc(db, 'transactions/other'), {
      ...transaction(999), ownerId: 'other', storeId: 'other-store',
      customerId: 'other-customer', createdAt: date, updatedAt: date,
    });
    await seed.commit();
  });
  const owned = (db, path, ownerId = 'owner') =>
    query(collection(db, path), where('ownerId', '==', ownerId));
  const entries = (db, ownerId = 'owner') => query(
    owned(db, 'transactions', ownerId),
    where('storeId', '==', 'store'),
    where('customerId', '==', 'customer'),
  );

  const db = controller();
  await assertSucceeds(getDocs(owned(db, 'customers')));
  await assertSucceeds(getDocs(owned(db, 'storeCustomers')));
  await assertSucceeds(getDocs(owned(db, 'transactions')));
  const total = await assertSucceeds(getCountFromServer(owned(db, 'transactions')));
  assert.equal(total.data().count, 3);
  const all = await assertSucceeds(getAggregateFromServer(entries(db), {
    count: count(), amount: sum('amount'),
  }));
  assert.equal(all.data().count, 3);
  assert.equal(all.data().amount, 390.75);
  const paid = await assertSucceeds(getAggregateFromServer(
    query(entries(db), where('type', '==', 'payment')),
    { amount: sum('amount') },
  ));
  assert.equal(paid.data().amount, 40.25);

  // A wholesaler cannot aggregate over another tenant's books.
  await assertFails(getCountFromServer(owned(owner(), 'transactions', 'other')));
  await assertFails(getAggregateFromServer(collection(owner(), 'transactions'), { amount: sum('amount') }));
});

test('owners cannot promote themselves or create stores', async () => {
  const db = owner();
  await assertFails(updateDoc(doc(db, 'users/owner'), { role: 'controller', updatedAt: serverTimestamp() }));
  await assertFails(setDoc(doc(db, 'stores/new'), {
    ...store('owner'), createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
});

test('controllers can administer stores and cannot manufacture controller profiles', async () => {
  const db = controller();
  await assertSucceeds(setDoc(doc(db, 'stores/new'), {
    ...store('owner'), createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(db, 'users/new-controller'), {
    ...profile('new-controller', 'controller'),
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(db, 'users/owner'), { role: 'controller', updatedAt: serverTimestamp() }));
});

test('new customer and first store link can be committed atomically', async () => {
  const db = owner();
  const batch = writeBatch(db);
  batch.set(doc(db, 'customers/new-customer'), {
    ...customer('owner'), createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  batch.set(doc(db, 'storeCustomers/store_new-customer'), {
    ...account('owner', 'store', 'new-customer'),
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  await assertSucceeds(batch.commit());
});

test('dangling and foreign customer links are rejected', async () => {
  const db = owner();
  for (const customerId of ['missing', 'other-customer']) {
    await assertFails(setDoc(doc(db, `storeCustomers/store_${customerId}`), {
      ...account('owner', 'store', customerId),
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    }));
  }
});

test('suspended stores remain readable and reject financial writes', async () => {
  const db = owner();
  await assertSucceeds(getDoc(doc(db, 'stores/suspended')));
  await assertFails(setDoc(doc(db, 'transactions/new'), {
    ...transaction(), storeId: 'suspended',
  }));
  await assertFails(updateDoc(doc(db, 'storeCustomers/suspended_customer'), {
    openingBalance: 30, updatedAt: serverTimestamp(),
  }));
});

test('suspended and unverified wholesalers cannot use active ledger privileges', async () => {
  const unverified = env.authenticatedContext('owner', {
    email: 'owner@example.com', email_verified: false,
  }).firestore();
  await assertFails(getDoc(doc(unverified, 'customers/customer')));
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'users/owner'), profile('owner', 'wholesaler', 'suspended'));
  });
  await assertFails(setDoc(doc(owner(), 'transactions/new'), transaction()));
});

test('valid two-decimal money is accepted including binary rounding cases', async () => {
  const db = owner();
  for (const amount of [0.01, 0.29, 2.55, 19.99, 100000000]) {
    await assertSucceeds(setDoc(doc(db, `transactions/amount-${amount}`), transaction(amount)));
  }
});

test('fractions below one poisha and non-finite or out-of-range money are rejected', async () => {
  const db = owner();
  for (const amount of [1.005, 0.001, Number.NaN, Number.POSITIVE_INFINITY, -1, 100000000.01]) {
    await assertFails(setDoc(doc(db, 'transactions/new'), transaction(amount)));
  }
  await assertFails(updateDoc(doc(db, 'storeCustomers/store_customer'), {
    openingBalance: 1.005, updatedAt: serverTimestamp(),
  }));
});

test('updates cannot move entries to another store or change their owner', async () => {
  const db = owner();
  await assertSucceeds(setDoc(doc(db, 'transactions/new'), transaction()));
  await assertFails(updateDoc(doc(db, 'transactions/new'), {
    storeId: 'other-store', updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(db, 'transactions/new'), {
    ownerId: 'other', updatedAt: serverTimestamp(),
  }));
  await assertFails(deleteDoc(doc(db, 'transactions/new')));
  await assertFails(updateDoc(doc(db, 'customers/customer'), {
    ownerId: 'other', updatedAt: serverTimestamp(),
  }));
});

test('future dates are refused when set but never block correcting an entry', async () => {
  const db = owner();
  const future = Timestamp.fromDate(new Date(Date.now() + 3 * 24 * 60 * 60 * 1000));
  await assertFails(setDoc(doc(db, 'transactions/ahead'), { ...transaction(), date: future }));

  // An entry saved from a phone whose clock ran ahead.
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'transactions/skewed'), {
      ...transaction(), date: future, createdAt: date, updatedAt: date,
    });
  });
  await assertSucceeds(updateDoc(doc(db, 'transactions/skewed'), {
    description: 'Corrected', updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(doc(db, 'transactions/skewed'), {
    date, updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(db, 'transactions/skewed'), {
    date: future, updatedAt: serverTimestamp(),
  }));
});

test('a profile edit leaves the customer status to its own write', async () => {
  const db = owner();
  await assertSucceeds(updateDoc(doc(db, 'customers/customer'), {
    shopName: 'Renamed', updatedAt: serverTimestamp(),
  }));
  let saved;
  await env.withSecurityRulesDisabled(async (context) => {
    saved = (await getDoc(doc(context.firestore(), 'customers/customer'))).data();
  });
  if (saved?.active !== true || saved?.shopName !== 'Renamed') {
    throw new Error('A partial profile update must keep the stored status.');
  }
});

test('invalid schemas and overlong fields are rejected on updates', async () => {
  const db = owner();
  await assertFails(updateDoc(doc(db, 'customers/customer'), {
    notes: 'x'.repeat(2001), updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(db, 'customers/customer'), {
    active: 'true', updatedAt: serverTimestamp(),
  }));
  await assertFails(updateDoc(doc(db, 'customers/customer'), {
    role: 'controller', updatedAt: serverTimestamp(),
  }));
});

test('only the verified invited email may claim its invitation atomically', async () => {
  const email = 'invited@example.com';
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `wholesalerInvites/${email}`), invite(email));
  });
  const claim = (verified) => {
    const db = env.authenticatedContext('invited', { email, email_verified: verified }).firestore();
    const batch = writeBatch(db);
    batch.set(doc(db, 'users/invited'), {
      ...profile('invited', 'wholesaler', 'pending'), email, displayName: 'Invited owner',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    batch.set(doc(db, 'businesses/invited'), {
      ...business('invited', 'pending'), email,
      businessName: 'Invited business', ownerName: 'Invited owner',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    batch.update(doc(db, `wholesalerInvites/${email}`), {
      status: 'registered', claimedBy: 'invited',
      registeredAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    return batch.commit();
  };
  await assertFails(claim(false));
  await assertSucceeds(claim(true));
});

test('registration cannot skip consuming the invitation', async () => {
  const email = 'invited@example.com';
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `wholesalerInvites/${email}`), invite(email));
  });
  const db = env.authenticatedContext('invited', { email, email_verified: true }).firestore();
  const registration = () => {
    const batch = writeBatch(db);
    batch.set(doc(db, 'users/invited'), {
      ...profile('invited', 'wholesaler', 'pending'), email, displayName: 'Invited owner',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    batch.set(doc(db, 'businesses/invited'), {
      ...business('invited', 'pending'), email,
      businessName: 'Invited business', ownerName: 'Invited owner',
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    });
    return batch;
  };
  // Profile and business without the claim: the invite would stay reusable.
  await assertFails(registration().commit());
  // Claim without the profile and business: the invite would be burned.
  await assertFails(updateDoc(doc(db, `wholesalerInvites/${email}`), {
    status: 'registered', claimedBy: 'invited',
    registeredAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
});

const signUp = (uid, { verified = true, email = `${uid}@example.com`, user = {}, biz = {}, withBusiness = true } = {}) => {
  const db = env.authenticatedContext(uid, { email, email_verified: verified }).firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, `users/${uid}`), {
    ...profile(uid), email, displayName: 'New owner',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...user,
  });
  if (withBusiness) {
    batch.set(doc(db, `businesses/${uid}`), {
      ...business(uid), email, ownerName: 'New owner', createdBy: uid,
      createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...biz,
    });
  }
  return batch.commit();
};

test('anyone with a verified email may open an active account of their own', async () => {
  await assertFails(signUp('newcomer', { verified: false }));
  await assertFails(signUp('newcomer', { withBusiness: false }));
  await assertFails(signUp('newcomer', { user: { role: 'controller', businessId: '' } }));
  await assertFails(signUp('newcomer', { biz: { createdBy: 'controller' } }));
  await assertFails(signUp('newcomer', { biz: { ownerName: 'Someone else' } }));
  await assertFails(signUp('newcomer', { user: { email: 'other@example.com' } }));
  await assertSucceeds(signUp('newcomer'));
  // Signing up again cannot reset the account.
  await assertFails(signUp('newcomer'));
});

test('a self sign-up has no store and so no ledger', async () => {
  await assertSucceeds(signUp('newcomer'));
  const db = env.authenticatedContext('newcomer', {
    email: 'newcomer@example.com', email_verified: true,
  }).firestore();
  await assertFails(setDoc(doc(db, 'stores/mine'), store('newcomer')));
  await assertFails(setDoc(doc(db, 'storeCustomers/store_customer2'), {
    ...account('newcomer', 'store', 'customer2'),
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
  await assertFails(setDoc(doc(db, 'transactions/t1'), {
    ...transaction(), ownerId: 'newcomer',
  }));
});

test('a waiting invitation must be claimed, not bypassed', async () => {
  const email = 'invited@example.com';
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), `wholesalerInvites/${email}`), invite(email));
  });
  await assertFails(signUp('invited', { email }));
  // Claiming it opens an active account at once.
  const db = env.authenticatedContext('invited', { email, email_verified: true }).firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, 'users/invited'), {
    ...profile('invited'), email, displayName: 'Invited owner',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  batch.set(doc(db, 'businesses/invited'), {
    ...business('invited'), email,
    businessName: 'Invited business', ownerName: 'Invited owner',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  batch.update(doc(db, `wholesalerInvites/${email}`), {
    status: 'registered', claimedBy: 'invited',
    registeredAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  await assertSucceeds(batch.commit());
});

const storeRequest = (ownerId = 'owner') => ({
  ownerId, storeName: 'New store', ownerName: 'Owner', location: 'Dhaka',
  phone: '01700000000', notes: '', status: 'pending', rejectionReason: '',
  reviewedBy: '', storeId: '', reviewedAt: null,
  createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
});
const requestStore = (db, id) => {
  const batch = writeBatch(db);
  batch.set(doc(db, `storeRequests/${id}`), storeRequest());
  batch.set(doc(db, 'storeRequestSlots/owner'), {
    requestId: id, updatedAt: serverTimestamp(),
  });
  return batch.commit();
};

test('a wholesaler has at most one pending store request', async () => {
  const db = owner();
  // A request that does not take the slot is refused.
  await assertFails(setDoc(doc(db, 'storeRequests/loose'), storeRequest()));
  await assertSucceeds(requestStore(db, 'first'));
  await assertFails(requestStore(db, 'second'));
  // The slot cannot be pointed at a request that already exists.
  await assertFails(setDoc(doc(db, 'storeRequestSlots/owner'), {
    requestId: 'first', updatedAt: serverTimestamp(),
  }));

  // Once the controller decides, the next request may go in.
  const reviewer = controller();
  await assertSucceeds(updateDoc(doc(reviewer, 'storeRequests/first'), {
    status: 'rejected', rejectionReason: 'Incomplete', reviewedBy: 'controller',
    reviewedAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(requestStore(db, 'second'));
  await assertFails(requestStore(db, 'third'));
});

test('a store request slot belongs to its own wholesaler', async () => {
  const other = env.authenticatedContext('other', {
    email: 'other@example.com', email_verified: true,
  }).firestore();
  await assertFails(requestStore(other, 'foreign'));
  await assertFails(getDoc(doc(other, 'storeRequestSlots/owner')));
});

test('inactive customers keep correctable history but take no new entries', async () => {
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'customers/inactive'), { ...customer('owner'), active: false });
    await setDoc(doc(db, 'storeCustomers/store_inactive'), account('owner', 'store', 'inactive'));
    await setDoc(doc(db, 'transactions/history'), {
      ...transaction(), customerId: 'inactive', createdAt: date, updatedAt: date,
    });
    await setDoc(doc(db, 'transactions/active-entry'), {
      ...transaction(), createdAt: date, updatedAt: date,
    });
  });
  const db = owner();
  await assertFails(setDoc(doc(db, 'transactions/new-entry'), {
    ...transaction(), customerId: 'inactive',
  }));
  await assertFails(updateDoc(doc(db, 'transactions/active-entry'), {
    customerId: 'inactive', updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(doc(db, 'transactions/history'), {
    amount: 20, updatedAt: serverTimestamp(),
  }));
});

test('store links commit in chunks of eight within the rules lookup budget', async () => {
  const storeIds = Array.from({ length: 16 }, (_, i) => `bulk-${i}`);
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const seed = writeBatch(db);
    for (const id of storeIds) seed.set(doc(db, `stores/${id}`), store('owner'));
    await seed.commit();
  });
  const db = owner();
  const link = (storeId) => ({
    ...account('owner', storeId, 'bulk-customer'),
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  // First chunk: the customer and eight links, atomically.
  const first = writeBatch(db);
  first.set(doc(db, 'customers/bulk-customer'), {
    ...customer('owner'), createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  for (const id of storeIds.slice(0, 8)) {
    first.set(doc(db, `storeCustomers/${id}_bulk-customer`), link(id));
  }
  await assertSucceeds(first.commit());
  // Follow-up chunk on an existing customer: a profile edit plus eight more links.
  const second = writeBatch(db);
  second.update(doc(db, 'customers/bulk-customer'), {
    notes: 'Updated', updatedAt: serverTimestamp(),
  });
  for (const id of storeIds.slice(8)) {
    second.set(doc(db, `storeCustomers/${id}_bulk-customer`), link(id));
  }
  await assertSucceeds(second.commit());
});

test('account terms are optional, validated and limited to the owner', async () => {
  const db = owner();
  const ref = doc(db, 'storeCustomers/store_customer');
  const promiseDate = Timestamp.fromDate(new Date('2026-12-15T00:00:00Z'));

  // An account saved before terms existed takes them, and its other fields
  // stay editable without them.
  await assertSucceeds(updateDoc(ref, {
    creditLimit: 50000, promiseDate, updatedAt: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(ref, {
    openingBalance: 20, updatedAt: serverTimestamp(),
  }));
  // A promise is cleared with null and a limit with zero.
  await assertSucceeds(updateDoc(ref, {
    creditLimit: 0, promiseDate: null, updatedAt: serverTimestamp(),
  }));

  for (const terms of [
    { creditLimit: -1 },
    { creditLimit: 100000000.01 },
    { creditLimit: 10.001 },
    { creditLimit: '5000' },
    { promiseDate: '2026-12-15' },
    { promiseDate: 20261215 },
  ]) {
    await assertFails(updateDoc(ref, { ...terms, updatedAt: serverTimestamp() }));
  }

  // Terms are a write like any other: not on a suspended store's account,
  // and never on another wholesaler's.
  await assertFails(updateDoc(doc(db, 'storeCustomers/suspended_customer'), {
    creditLimit: 50000, updatedAt: serverTimestamp(),
  }));
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), 'storeCustomers/other-store_other-customer'),
      account('other', 'other-store', 'other-customer'),
    );
  });
  await assertFails(updateDoc(doc(db, 'storeCustomers/other-store_other-customer'), {
    creditLimit: 50000, updatedAt: serverTimestamp(),
  }));
});

test('a new account may carry terms and still needs every required field', async () => {
  const db = owner();
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'customers/second'), customer('owner'));
  });
  await assertSucceeds(setDoc(doc(db, 'storeCustomers/store_second'), {
    ...account('owner', 'store', 'second'), creditLimit: 25000, promiseDate: null,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'customers/third'), customer('owner'));
  });
  await assertFails(setDoc(doc(db, 'storeCustomers/store_third'), {
    ...account('owner', 'store', 'third'), creditLimit: 25000, dueDate: date,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  }));
});
