const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {setGlobalOptions} = require('firebase-functions/v2');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');

initializeApp();
setGlobalOptions({region: 'asia-south1', maxInstances: 10});

const db = getFirestore();
const auth = getAuth();

async function requireController(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Sign in as the system controller.');
  }

  const controllerRef = db.collection('users').doc(request.auth.uid);
  const controllerSnapshot = await controllerRef.get();
  const controller = controllerSnapshot.data();

  if (!controllerSnapshot.exists || controller?.role !== 'controller' || controller?.active !== true) {
    throw new HttpsError('permission-denied', 'Only the active system controller can perform this action.');
  }

  return request.auth.uid;
}

function requiredString(value, field, minLength = 1) {
  if (typeof value !== 'string' || value.trim().length < minLength) {
    throw new HttpsError('invalid-argument', `${field} is required.`);
  }
  return value.trim();
}

function validEmail(value) {
  const email = requiredString(value, 'Email').toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new HttpsError('invalid-argument', 'Enter a valid email address.');
  }
  return email;
}

function validPassword(value) {
  const password = requiredString(value, 'Temporary password', 8);
  if (password.length < 8) {
    throw new HttpsError('invalid-argument', 'Temporary password must contain at least 8 characters.');
  }
  return password;
}

exports.createWholesaler = onCall(async (request) => {
  const controllerUid = await requireController(request);
  const data = request.data || {};
  const businessName = requiredString(data.businessName, 'Business name');
  const ownerName = requiredString(data.ownerName, 'Owner name');
  const email = validEmail(data.email);
  const phone = requiredString(data.phone, 'Phone number');
  const temporaryPassword = validPassword(data.temporaryPassword);

  let userRecord;
  try {
    userRecord = await auth.createUser({
      email,
      password: temporaryPassword,
      displayName: ownerName,
      disabled: false,
      emailVerified: false,
    });
  } catch (error) {
    if (error.code === 'auth/email-already-exists') {
      throw new HttpsError('already-exists', 'A login account already uses this email.');
    }
    throw new HttpsError('internal', error.message || 'Could not create the login account.');
  }

  const now = FieldValue.serverTimestamp();
  const userRef = db.collection('users').doc(userRecord.uid);
  const businessRef = db.collection('businesses').doc(userRecord.uid);
  const batch = db.batch();

  batch.set(userRef, {
    email,
    displayName: ownerName,
    role: 'wholesaler',
    active: true,
    businessId: userRecord.uid,
    createdBy: controllerUid,
    createdAt: now,
    updatedAt: now,
  });

  batch.set(businessRef, {
    businessName,
    ownerName,
    email,
    phone,
    status: 'active',
    createdBy: controllerUid,
    createdAt: now,
    updatedAt: now,
  });

  try {
    await batch.commit();
  } catch (error) {
    await auth.deleteUser(userRecord.uid).catch(() => undefined);
    throw new HttpsError('internal', 'The login was rolled back because the business profile could not be saved.');
  }

  return {uid: userRecord.uid, businessId: userRecord.uid};
});

exports.updateWholesalerProfile = onCall(async (request) => {
  await requireController(request);
  const data = request.data || {};
  const uid = requiredString(data.uid, 'Wholesaler UID');
  const businessName = requiredString(data.businessName, 'Business name');
  const ownerName = requiredString(data.ownerName, 'Owner name');
  const email = validEmail(data.email);
  const phone = requiredString(data.phone, 'Phone number');

  const userRef = db.collection('users').doc(uid);
  const businessRef = db.collection('businesses').doc(uid);
  const [userSnapshot, businessSnapshot] = await Promise.all([
    userRef.get(),
    businessRef.get(),
  ]);

  if (!userSnapshot.exists || !businessSnapshot.exists || userSnapshot.data()?.role !== 'wholesaler') {
    throw new HttpsError('not-found', 'Wholesaler account not found.');
  }

  try {
    await auth.updateUser(uid, {email, displayName: ownerName});
  } catch (error) {
    if (error.code === 'auth/email-already-exists') {
      throw new HttpsError('already-exists', 'Another login account already uses this email.');
    }
    throw new HttpsError('internal', error.message || 'Could not update the login account.');
  }

  const batch = db.batch();
  batch.update(userRef, {
    email,
    displayName: ownerName,
    updatedAt: FieldValue.serverTimestamp(),
  });
  batch.update(businessRef, {
    businessName,
    ownerName,
    email,
    phone,
    updatedAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();

  return {uid};
});

exports.setWholesalerStatus = onCall(async (request) => {
  await requireController(request);
  const uid = requiredString(request.data?.uid, 'Wholesaler UID');
  const status = request.data?.status;
  if (!['active', 'suspended'].includes(status)) {
    throw new HttpsError('invalid-argument', 'Status must be active or suspended.');
  }

  const userRef = db.collection('users').doc(uid);
  const businessRef = db.collection('businesses').doc(uid);
  const [userSnapshot, businessSnapshot] = await Promise.all([
    userRef.get(),
    businessRef.get(),
  ]);

  if (!userSnapshot.exists || !businessSnapshot.exists || userSnapshot.data()?.role !== 'wholesaler') {
    throw new HttpsError('not-found', 'Wholesaler account not found.');
  }

  const active = status === 'active';
  const batch = db.batch();
  batch.update(userRef, {active, updatedAt: FieldValue.serverTimestamp()});
  batch.update(businessRef, {status, updatedAt: FieldValue.serverTimestamp()});
  await batch.commit();

  return {uid, status};
});

exports.setWholesalerPassword = onCall(async (request) => {
  await requireController(request);
  const uid = requiredString(request.data?.uid, 'Wholesaler UID');
  const temporaryPassword = validPassword(request.data?.temporaryPassword);

  const userSnapshot = await db.collection('users').doc(uid).get();
  if (!userSnapshot.exists || userSnapshot.data()?.role !== 'wholesaler') {
    throw new HttpsError('not-found', 'Wholesaler account not found.');
  }

  await auth.updateUser(uid, {password: temporaryPassword});
  await userSnapshot.ref.update({updatedAt: FieldValue.serverTimestamp()});
  return {uid};
});
