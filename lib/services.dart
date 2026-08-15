import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

/// Whether a write reached the server or is still queued on this device.
///
/// Firestore applies every write to its local cache first and only completes
/// the returned future once the server has committed it. That cache is enabled
/// by default on Android and iOS (but not on web), so a write made without a
/// usable connection leaves the future pending indefinitely while listeners
/// already report the new value. Without this distinction the UI claims a save
/// that the server never received — or, worse, says nothing at all because the
/// await never returns.
enum WriteOutcome {
  /// The server committed the write. It is visible to every other device.
  synced,

  /// The write is stored on this device and still queued. Firestore retries it
  /// on its own, including after a restart, once the connection is back.
  pending,
}

/// Waits up to [timeout] for the server to acknowledge [write].
///
/// The write is never cancelled: a [WriteOutcome.pending] result means it is
/// still in Firestore's retry queue and will sync by itself. The error handler
/// stays attached whether or not the timeout fired, so a late rejection is
/// always observed rather than surfacing as an unhandled async error.
Future<WriteOutcome> acknowledgeWrite(
  Future<void> write, {
  required Duration timeout,
}) {
  final completer = Completer<WriteOutcome>();
  final timer = Timer(timeout, () {
    if (!completer.isCompleted) completer.complete(WriteOutcome.pending);
  });
  write.then(
    (_) {
      timer.cancel();
      if (!completer.isCompleted) completer.complete(WriteOutcome.synced);
    },
    onError: (Object error, StackTrace stackTrace) {
      timer.cancel();
      // Already reported as pending? The caller has moved on, but the error
      // still has to be consumed here so it is not left unhandled.
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    },
  );
  return completer.future;
}

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  String get currentEmail => _auth.currentUser?.email ?? '';

  String normalizeIdentity(String value) {
    final identity = value.trim().toLowerCase();
    return identity.contains('@') ? identity : '$identity@wholesalemate.app';
  }

  Future<void> signIn(String usernameOrEmail, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: normalizeIdentity(usernameOrEmail),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
          throw const AuthFailure('Incorrect username or password.');
        case 'user-disabled':
          throw const AuthFailure('This login account has been disabled.');
        case 'too-many-requests':
          throw const AuthFailure(
            'Too many unsuccessful attempts. Please wait and try again.',
          );
        case 'network-request-failed':
          throw const AuthFailure('Please check your internet connection.');
        default:
          throw AuthFailure(error.message ?? 'Could not sign in.');
      }
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: normalizeIdentity(email));
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(error.message ?? 'Could not send the reset email.');
    }
  }

  Future<void> signOut() => _auth.signOut();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class ProfileService {
  ProfileService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<AppUserProfile?> watchProfile(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUserProfile.fromDocument(doc) : null);
}

class InvitationRegistrationService {
  InvitationRegistrationService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String _normalizeEmail(String value) => value.trim().toLowerCase();

  Future<void> register({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (!normalizedEmail.contains('@') || normalizedEmail.contains('/')) {
      throw const RegistrationFailure('Enter a valid invited email address.');
    }

    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'email-already-in-use':
          throw const RegistrationFailure(
            'An account already exists for this email. Use Sign in or Forgot password.',
          );
        case 'weak-password':
          throw const RegistrationFailure('Use a stronger password.');
        case 'invalid-email':
          throw const RegistrationFailure('Enter a valid email address.');
        default:
          throw RegistrationFailure(
              error.message ?? 'Could not create account.');
      }
    }

    final user = credential.user;
    if (user == null) {
      throw const RegistrationFailure('Firebase did not create the account.');
    }

    try {
      final inviteRef =
          _firestore.collection('wholesalerInvites').doc(normalizedEmail);
      final inviteSnapshot = await inviteRef.get();
      if (!inviteSnapshot.exists) {
        throw const RegistrationFailure(
          'No WholesaleMate invitation exists for this email.',
        );
      }
      final invite = WholesalerInvite.fromDocument(inviteSnapshot);
      if (!invite.isWaiting) {
        throw const RegistrationFailure(
          'This invitation has already been completed or cancelled.',
        );
      }

      final now = FieldValue.serverTimestamp();
      final batch = _firestore.batch();
      batch.set(_firestore.collection('users').doc(user.uid), {
        'email': normalizedEmail,
        'displayName': invite.ownerName,
        'role': 'wholesaler',
        'active': false,
        'status': 'pending',
        'businessId': user.uid,
        'createdAt': now,
        'updatedAt': now,
      });
      batch.set(_firestore.collection('businesses').doc(user.uid), {
        'businessName': invite.businessName,
        'ownerName': invite.ownerName,
        'email': normalizedEmail,
        'phone': invite.phone,
        'status': 'pending',
        'createdBy': invite.createdBy,
        'createdAt': now,
        'updatedAt': now,
      });
      batch.update(inviteRef, {
        'status': 'registered',
        'claimedBy': user.uid,
        'registeredAt': now,
        'updatedAt': now,
      });
      await batch.commit();
    } catch (error) {
      try {
        await user.delete();
      } catch (_) {
        await _auth.signOut();
      }
      if (error is RegistrationFailure) rethrow;
      throw RegistrationFailure(
        'Could not complete the invitation: ${error.toString()}',
      );
    }
  }
}

class RegistrationFailure implements Exception {
  const RegistrationFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class FirestoreService {
  FirestoreService({
    required this.ownerId,
    FirebaseFirestore? firestore,
    this.ackTimeout = const Duration(seconds: 8),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String ownerId;
  final FirebaseFirestore _firestore;

  /// How long to wait for the server to confirm a write before reporting it as
  /// [WriteOutcome.pending]. Long enough for a slow mobile connection, short
  /// enough that the user is not left without any feedback.
  final Duration ackTimeout;

  Future<WriteOutcome> _acknowledge(Future<void> write) =>
      acknowledgeWrite(write, timeout: ackTimeout);

  CollectionReference<Map<String, dynamic>> get _customers =>
      _firestore.collection('customers');
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('transactions');
  CollectionReference<Map<String, dynamic>> get _stores =>
      _firestore.collection('stores');
  CollectionReference<Map<String, dynamic>> get _storeRequests =>
      _firestore.collection('storeRequests');
  CollectionReference<Map<String, dynamic>> get _storeCustomers =>
      _firestore.collection('storeCustomers');

  /// The signed-in wholesaler's own business profile. Used for the shop name
  /// shown in the sidebar and signed at the end of WhatsApp reminders.
  Stream<BusinessAccount?> watchBusiness() => _firestore
      .collection('businesses')
      .doc(ownerId)
      .snapshots()
      .map((doc) => doc.exists ? BusinessAccount.fromDocument(doc) : null);

  Stream<List<Customer>> watchCustomers() => _customers
      .where('ownerId', isEqualTo: ownerId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Customer.fromDocument).toList());

  Stream<List<LedgerTransaction>> watchTransactions() => _transactions
          .where('ownerId', isEqualTo: ownerId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        final items = snapshot.docs.map(LedgerTransaction.fromDocument).toList()
          ..sort(LedgerTransaction.byNewest);
        return items;
      });

  /// Every store under this wholesaler, newest first.
  ///
  /// These collections are sorted in memory rather than with `orderBy` so a
  /// plain equality filter is enough and Firestore's automatic single-field
  /// indexes cover them — no composite index to deploy.
  Stream<List<Store>> watchStores() => _stores
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((snapshot) {
        final items = snapshot.docs.map(Store.fromDocument).toList()
          ..sort((a, b) => _byNewestCreated(a.createdAt, b.createdAt));
        return items;
      });

  Stream<List<StoreRequest>> watchStoreRequests() => _storeRequests
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((snapshot) {
        final items = snapshot.docs.map(StoreRequest.fromDocument).toList()
          ..sort((a, b) => _byNewestCreated(a.createdAt, b.createdAt));
        return items;
      });

  /// Every customer-to-store link under this wholesaler.
  ///
  /// Loaded whole and scoped by store in memory: a wholesaler's link set is
  /// small, and holding it all makes the combined dashboard and the store
  /// switcher free rather than a new query per store.
  Stream<List<StoreCustomer>> watchStoreCustomers() => _storeCustomers
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(StoreCustomer.fromDocument).toList());

  /// Newest first, treating a missing timestamp as the newest.
  ///
  /// A document written moments ago still has an unresolved server timestamp,
  /// so `createdAt` reads as null until the write lands. That document is the
  /// most recent one, not the oldest — sorting it to the bottom would drop a
  /// just-filed store request out of sight at exactly the moment the
  /// wholesaler looks for it.
  static int _byNewestCreated(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    return b.compareTo(a);
  }

  /// Files a request to open a new store. The store itself does not exist yet
  /// and cannot be used until the controller approves it.
  Future<WriteOutcome> createStoreRequest(StoreRequest request) =>
      _acknowledge(_storeRequests.add(request.toCreateMap(ownerId: ownerId)));

  /// Updates the contact details of a store. The name and status are owned by
  /// the controller and are rejected by the rules if included here.
  Future<WriteOutcome> updateStore(Store store) async {
    if (store.id.trim().isEmpty) {
      throw ArgumentError.value(store.id, 'store.id', 'Store id is required.');
    }
    return _acknowledge(_stores.doc(store.id).update(store.toUpdateMap()));
  }

  /// Creates a shared customer identity together with its store accounts.
  ///
  /// Both go in one batch, so a customer can never exist without the store
  /// links that make them reachable, nor a link without its customer.
  /// [accounts] carry the per-store opening balance and notes; the new
  /// customer id is stamped onto each one here.
  Future<WriteOutcome> createCustomer(
    Customer customer, {
    required Iterable<StoreCustomer> accounts,
  }) {
    if (accounts.isEmpty) {
      throw ArgumentError.value(
        accounts,
        'accounts',
        'A customer must belong to at least one store.',
      );
    }
    final batch = _firestore.batch();
    final customerRef = _customers.doc();
    batch.set(customerRef, customer.toCreateMap(ownerId: ownerId));
    for (final account in accounts) {
      final link = StoreCustomer(
        storeId: account.storeId,
        customerId: customerRef.id,
        openingBalance: account.openingBalance,
        notes: account.notes,
        active: account.active,
      );
      batch.set(
        _storeCustomers.doc(link.id),
        link.toCreateMap(ownerId: ownerId),
      );
    }
    return _acknowledge(batch.commit());
  }

  /// Updates a customer's shared identity and one store account together.
  ///
  /// Batched because the opening balance and the profile are edited on one
  /// form: saving half of that form would leave the ledger disagreeing with
  /// what the wholesaler just confirmed.
  Future<WriteOutcome> updateCustomerWithAccount(
    Customer customer,
    StoreCustomer account,
  ) {
    if (customer.id.trim().isEmpty) {
      throw ArgumentError.value(
        customer.id,
        'customer.id',
        'Customer id must not be empty.',
      );
    }
    _requireLinkIdentity(account);
    final batch = _firestore.batch();
    batch.update(_customers.doc(customer.id), customer.toUpdateMap());
    batch.update(_storeCustomers.doc(account.id), account.toUpdateMap());
    return _acknowledge(batch.commit());
  }

  /// Adds an existing customer to another store, reusing their shared identity
  /// instead of duplicating the profile.
  Future<WriteOutcome> assignCustomerToStore(StoreCustomer account) {
    _requireLinkIdentity(account);
    return _acknowledge(
      _storeCustomers.doc(account.id).set(account.toCreateMap(ownerId: ownerId)),
    );
  }

  /// Updates one store account: its opening balance, store notes or active
  /// flag. The store and customer it links are part of the document id and
  /// cannot be changed here.
  Future<WriteOutcome> updateStoreCustomer(StoreCustomer account) {
    _requireLinkIdentity(account);
    return _acknowledge(
      _storeCustomers.doc(account.id).update(account.toUpdateMap()),
    );
  }

  /// Saves a customer's shared profile and their whole set of store accounts
  /// in one batch.
  ///
  /// The store picker and the profile are one form, so they commit together:
  /// landing half of it would leave a customer assigned to stores the
  /// wholesaler did not confirm, or vice versa.
  ///
  /// Unticking a store deactivates its account rather than removing it — the
  /// sales and payments recorded against that store have to survive, and the
  /// rules forbid deleting financial records outright.
  Future<WriteOutcome> saveCustomerAndStores(
    Customer customer, {
    required Iterable<StoreCustomer> desired,
    required Iterable<StoreCustomer> existing,
  }) {
    if (customer.id.trim().isEmpty) {
      throw ArgumentError.value(
        customer.id,
        'customer.id',
        'Customer id must not be empty.',
      );
    }
    // [desired] may legitimately be empty: the caller only passes accounts at
    // stores it can actually write to, so a customer left with nothing but an
    // account at a suspended store arrives here with an empty set and the
    // remaining active links simply being switched off. The form is what
    // guarantees a customer never ends up belonging to no store at all.

    final existingById = {for (final account in existing) account.id: account};
    final desiredById = {for (final account in desired) account.id: account};
    final batch = _firestore.batch();
    batch.update(_customers.doc(customer.id), customer.toUpdateMap());

    for (final account in desiredById.values) {
      _requireLinkIdentity(account);
      final ref = _storeCustomers.doc(account.id);
      if (existingById.containsKey(account.id)) {
        batch.update(ref, account.toUpdateMap());
      } else {
        batch.set(ref, account.toCreateMap(ownerId: ownerId));
      }
    }
    for (final account in existingById.values) {
      if (desiredById.containsKey(account.id) || !account.isActive) continue;
      batch.update(
        _storeCustomers.doc(account.id),
        account.copyWith(active: false).toUpdateMap(),
      );
    }
    return _acknowledge(batch.commit());
  }

  /// Applies the set of stores chosen for an existing customer.
  ///
  /// Unchecking a store deactivates the link rather than removing it. The sales
  /// and payments already recorded against that store have to survive — the
  /// rules forbid deleting financial records outright — so the account simply
  /// stops appearing in active views and can be switched back on later.
  Future<WriteOutcome> setCustomerStores({
    required Iterable<StoreCustomer> desired,
    required Iterable<StoreCustomer> existing,
  }) {
    final existingById = {for (final account in existing) account.id: account};
    final desiredById = {for (final account in desired) account.id: account};
    final batch = _firestore.batch();

    for (final account in desiredById.values) {
      _requireLinkIdentity(account);
      final current = existingById[account.id];
      if (current == null) {
        batch.set(
          _storeCustomers.doc(account.id),
          account.toCreateMap(ownerId: ownerId),
        );
      } else {
        batch.update(
          _storeCustomers.doc(account.id),
          account.copyWith(active: true).toUpdateMap(),
        );
      }
    }
    for (final account in existingById.values) {
      if (desiredById.containsKey(account.id) || !account.isActive) continue;
      batch.update(
        _storeCustomers.doc(account.id),
        account.copyWith(active: false).toUpdateMap(),
      );
    }
    return _acknowledge(batch.commit());
  }

  void _requireLinkIdentity(StoreCustomer account) {
    if (account.storeId.trim().isEmpty || account.customerId.trim().isEmpty) {
      throw ArgumentError.value(
        account.id,
        'account',
        'A store account needs both a store id and a customer id.',
      );
    }
  }

  Future<WriteOutcome> updateCustomer(Customer customer) async {
    if (customer.id.trim().isEmpty) {
      throw ArgumentError.value(
        customer.id,
        'customer.id',
        'Customer id must not be empty.',
      );
    }
    return _acknowledge(
      _customers.doc(customer.id).update(customer.toUpdateMap()),
    );
  }

  Future<WriteOutcome> setCustomerActive(Customer customer, bool active) async {
    if (customer.id.trim().isEmpty) {
      throw ArgumentError.value(
        customer.id,
        'customer.id',
        'Customer id must not be empty.',
      );
    }
    return _acknowledge(
      _customers.doc(customer.id).update({
        'active': active,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  Future<WriteOutcome> createTransaction(LedgerTransaction transaction) =>
      _acknowledge(_transactions.add(transaction.toCreateMap(ownerId: ownerId)));

  Future<WriteOutcome> updateTransaction(LedgerTransaction transaction) async {
    if (transaction.id.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.id,
        'transaction.id',
        'Transaction id must not be empty.',
      );
    }
    return _acknowledge(
      _transactions.doc(transaction.id).update(transaction.toUpdateMap()),
    );
  }
}

class SystemControllerService {
  SystemControllerService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String _normalizeEmail(String value) => value.trim().toLowerCase();

  Stream<List<BusinessAccount>> watchBusinesses() => _firestore
      .collection('businesses')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map(BusinessAccount.fromDocument).toList(),
      );

  Stream<List<WholesalerInvite>> watchInvites() => _firestore
      .collection('wholesalerInvites')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map(WholesalerInvite.fromDocument).toList(),
      );

  Stream<List<Customer>> watchAllCustomers() => _firestore
      .collection('customers')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Customer.fromDocument).toList());

  Stream<List<LedgerTransaction>> watchAllTransactions() => _firestore
          .collection('transactions')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        final items = snapshot.docs.map(LedgerTransaction.fromDocument).toList()
          ..sort(LedgerTransaction.byNewest);
        return items;
      });

  Stream<List<Store>> watchAllStores() =>
      _firestore.collection('stores').snapshots().map(
            (snapshot) => snapshot.docs.map(Store.fromDocument).toList(),
          );

  Stream<List<StoreCustomer>> watchAllStoreCustomers() =>
      _firestore.collection('storeCustomers').snapshots().map(
            (snapshot) => snapshot.docs.map(StoreCustomer.fromDocument).toList(),
          );

  /// Every store request across all wholesalers, pending ones first.
  Stream<List<StoreRequest>> watchAllStoreRequests() =>
      _firestore.collection('storeRequests').snapshots().map((snapshot) {
        final items = snapshot.docs.map(StoreRequest.fromDocument).toList()
          ..sort((a, b) {
            if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
            final aCreated = a.createdAt;
            final bCreated = b.createdAt;
            if (aCreated == null && bCreated == null) return 0;
            if (aCreated == null) return 1;
            if (bCreated == null) return -1;
            return bCreated.compareTo(aCreated);
          });
        return items;
      });

  /// Approves a store request and brings the store into existence.
  ///
  /// One batch: the store document and the stamped request either both land or
  /// neither does. A wholesaler can never create this document themselves —
  /// approval by a controller is the only path, which is what makes the request
  /// workflow meaningful rather than decorative.
  Future<void> approveStoreRequest(StoreRequest request) async {
    final controllerUid = _auth.currentUser?.uid;
    if (controllerUid == null) {
      throw const ControllerFailure('Controller login is required.');
    }
    if (!request.isPending) {
      throw const ControllerFailure('This request has already been reviewed.');
    }
    if (request.ownerId.trim().isEmpty) {
      throw const ControllerFailure('The request has no wholesaler attached.');
    }

    final batch = _firestore.batch();
    final storeRef = _firestore.collection('stores').doc();
    batch.set(
      storeRef,
      request.toStore().toCreateMap(
            ownerId: request.ownerId,
            createdBy: request.ownerId,
            approvedBy: controllerUid,
          ),
    );
    batch.update(_firestore.collection('storeRequests').doc(request.id), {
      'status': StoreRequestStatus.approved.name,
      'rejectionReason': '',
      'reviewedBy': controllerUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'storeId': storeRef.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not approve the store request.',
      );
    }
  }

  /// Rejects a store request, optionally recording why so the wholesaler can
  /// correct the details and apply again.
  Future<void> rejectStoreRequest(
    StoreRequest request, {
    String reason = '',
  }) async {
    final controllerUid = _auth.currentUser?.uid;
    if (controllerUid == null) {
      throw const ControllerFailure('Controller login is required.');
    }
    if (!request.isPending) {
      throw const ControllerFailure('This request has already been reviewed.');
    }
    final trimmed = reason.trim();
    if (trimmed.length > 500) {
      throw const ControllerFailure('The reason is too long.');
    }
    try {
      await _firestore.collection('storeRequests').doc(request.id).update({
        'status': StoreRequestStatus.rejected.name,
        'rejectionReason': trimmed,
        'reviewedBy': controllerUid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'storeId': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not reject the store request.',
      );
    }
  }

  /// Suspends or reactivates a single store.
  ///
  /// A suspended store stays readable so the wholesaler keeps sight of what
  /// each customer still owes it; the rules block every write.
  Future<void> setStoreStatus(String storeId, StoreStatus status) async {
    if (status == StoreStatus.pending) {
      throw const ControllerFailure('Choose active or suspended.');
    }
    try {
      await _firestore.collection('stores').doc(storeId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not update the store status.',
      );
    }
  }

  Future<void> createWholesalerInvite({
    required String businessName,
    required String ownerName,
    required String email,
    required String phone,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedBusiness = businessName.trim();
    final normalizedOwner = ownerName.trim();
    final normalizedPhone = phone.trim();
    if (!normalizedEmail.contains('@') || normalizedEmail.contains('/')) {
      throw const ControllerFailure('Enter a valid email without a slash.');
    }
    if (normalizedEmail.length > 254) {
      throw const ControllerFailure('The email address is too long.');
    }
    if (normalizedBusiness.isEmpty || normalizedBusiness.length > 160) {
      throw const ControllerFailure(
        'Business name must be between 1 and 160 characters.',
      );
    }
    if (normalizedOwner.isEmpty || normalizedOwner.length > 120) {
      throw const ControllerFailure(
        'Owner name must be between 1 and 120 characters.',
      );
    }
    if (normalizedPhone.length < 7 || normalizedPhone.length > 32) {
      throw const ControllerFailure(
        'Phone number must be between 7 and 32 characters.',
      );
    }
    final controllerUid = _auth.currentUser?.uid;
    if (controllerUid == null) {
      throw const ControllerFailure('Controller login is required.');
    }

    try {
      final inviteRef =
          _firestore.collection('wholesalerInvites').doc(normalizedEmail);
      final existingInvite = await inviteRef.get();
      if (existingInvite.exists &&
          (existingInvite.data()?['status'] as String? ?? '') != 'cancelled') {
        throw const ControllerFailure(
          'An invitation already exists for this email.',
        );
      }

      final existingBusiness = await _firestore
          .collection('businesses')
          .where('email', isEqualTo: normalizedEmail)
          .limit(1)
          .get();
      if (existingBusiness.docs.isNotEmpty) {
        throw const ControllerFailure(
          'A wholesaler account already exists for this email.',
        );
      }

      await inviteRef.set({
        'businessName': normalizedBusiness,
        'ownerName': normalizedOwner,
        'email': normalizedEmail,
        'phone': normalizedPhone,
        'status': 'invited',
        'createdBy': controllerUid,
        'claimedBy': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'registeredAt': null,
      });
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not create the wholesaler invitation.',
      );
    }
  }

  Future<void> cancelInvite(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    try {
      await _firestore
          .collection('wholesalerInvites')
          .doc(normalizedEmail)
          .update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not cancel the invitation.',
      );
    }
  }

  Future<void> updateWholesaler({
    required String uid,
    required String businessName,
    required String ownerName,
    required String phone,
  }) async {
    final batch = _firestore.batch();
    batch.update(_firestore.collection('businesses').doc(uid), {
      'businessName': businessName.trim(),
      'ownerName': ownerName.trim(),
      'phone': phone.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('users').doc(uid), {
      'displayName': ownerName.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      throw ControllerFailure(error.message ?? 'Could not update wholesaler.');
    }
  }

  Future<void> setWholesalerStatus(
    String uid,
    BusinessStatus status,
  ) async {
    if (status == BusinessStatus.pending) {
      throw const ControllerFailure('Choose active or suspended.');
    }
    final active = status == BusinessStatus.active;
    final batch = _firestore.batch();
    batch.update(_firestore.collection('businesses').doc(uid), {
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('users').doc(uid), {
      'active': active,
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not update account status.',
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: _normalizeEmail(email));
    } on FirebaseAuthException catch (error) {
      throw ControllerFailure(
        error.message ?? 'Could not send the password reset email.',
      );
    }
  }
}

class ControllerFailure implements Exception {
  const ControllerFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
