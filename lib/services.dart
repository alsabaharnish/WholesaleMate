import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'business_figures.dart';
import 'l10n/l10n.dart';
import 'models.dart';

/// Plain-language text for a failed write, starting with [fallback].
///
/// Backend and exception text is for developers: it is logged in debug builds
/// and never shown to the person using the app. The advice that follows
/// [fallback] is in the app language; [fallback] should be translated too.
String friendlyWriteError(Object error, String fallback) {
  if (kDebugMode) debugPrint('Write failed: $error');
  final code = error is FirebaseException ? error.code : null;
  final l10n = L10n.current;
  return switch (code) {
    'permission-denied' => l10n.svcWriteNotAllowed(fallback),
    'unavailable' || 'deadline-exceeded' => l10n.svcWriteOffline(fallback),
    'resource-exhausted' => l10n.svcWriteBusy(fallback),
    'unauthenticated' => l10n.svcWriteSignInAgain(fallback),
    'not-found' => l10n.svcWriteNotFound(fallback),
    _ => l10n.svcWriteRetry(fallback),
  };
}

/// Keeps provider details out of sign-in screens while offering an action the
/// account holder can take. Unknown provider errors use the caller's context.
String authenticationErrorMessage(
  FirebaseAuthException error, {
  required String fallback,
}) =>
    switch (error.code) {
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'user-not-found' ||
      'wrong-password' =>
        L10n.current.svcAuthIncorrectCredentials,
      'invalid-email' => L10n.current.svcAuthInvalidEmail,
      'email-already-in-use' => L10n.current.svcAuthEmailInUse,
      'weak-password' => L10n.current.svcAuthWeakPassword,
      'user-disabled' => L10n.current.svcAuthUserDisabled,
      'too-many-requests' ||
      'quota-exceeded' =>
        L10n.current.svcAuthTooManyRequests,
      'network-request-failed' => L10n.current.svcAuthNetwork,
      'requires-recent-login' ||
      'user-token-expired' ||
      'invalid-user-token' =>
        L10n.current.svcAuthSessionExpired,
      _ => fallback,
    };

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

/// Splits [items] into consecutive lists of at most [size] items.
List<List<T>> chunked<T>(List<T> items, int size) {
  if (size <= 0) throw ArgumentError.value(size, 'size', 'Must be positive.');
  return [
    for (var start = 0; start < items.length; start += size)
      items.sublist(start, (start + size).clamp(0, items.length)),
  ];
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
  void Function(Object error, StackTrace stackTrace)? onLateError,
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
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      } else {
        // The caller already received `pending`, but a later refusal is still
        // materially different from a write that eventually syncs. Give the
        // owning service a chance to tell the user that Firestore rolled the
        // optimistic local change back while still consuming the async error.
        onLateError?.call(error, stackTrace);
      }
    },
  );
  return completer.future;
}

/// [docs] newest first by `createdAt`.
///
/// A document this device has just written carries an unresolved server
/// timestamp, so it reads as having none; it is the newest and goes first.
/// A document that genuinely has no write time is legacy data and goes last.
List<DocumentSnapshot<Map<String, dynamic>>> newestCreatedFirst(
  Iterable<DocumentSnapshot<Map<String, dynamic>>> docs,
) {
  final now = DateTime.now();
  DateTime? createdAt(DocumentSnapshot<Map<String, dynamic>> doc) {
    final value = doc.data()?['createdAt'];
    if (value is Timestamp) return value.toDate();
    return doc.metadata.hasPendingWrites ? now : null;
  }

  final keyed = [for (final doc in docs) (doc: doc, at: createdAt(doc))];
  keyed.sort((a, b) {
    final aAt = a.at;
    final bAt = b.at;
    if (aAt == null && bAt == null) return 0;
    if (aAt == null) return 1;
    if (bAt == null) return -1;
    return bAt.compareTo(aAt);
  });
  return [for (final entry in keyed) entry.doc];
}

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  // `userChanges` also emits after `User.reload()`, which is how the email
  // verification screen refreshes the signed-in user's token and unlocks the
  // invitation flow without requiring a sign-out/sign-in round trip.
  Stream<User?> get authChanges => _auth.userChanges();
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
      throw AuthFailure(authenticationErrorMessage(
        error,
        fallback: L10n.current.svcSignInFailed,
      ));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: normalizeIdentity(email));
    } on FirebaseAuthException catch (error) {
      // A reset request must not reveal whether the email has an account.
      if (error.code == 'user-not-found') return;
      throw AuthFailure(authenticationErrorMessage(
        error,
        fallback: L10n.current.svcResetEmailFailed,
      ));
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

  /// The signed-in user's profile, or null once the server confirms there is
  /// none (an invitation still waiting to be claimed).
  ///
  /// A missing document read from the device cache only means the profile has
  /// not been downloaded yet — a first launch while offline — so it is skipped
  /// rather than sending an active wholesaler to finish a registration that
  /// already happened. Metadata changes are included so the server's answer
  /// still arrives when it agrees that the document does not exist.
  Stream<AppUserProfile?> watchProfile(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => doc.exists || !doc.metadata.isFromCache)
      .map((doc) => doc.exists ? AppUserProfile.fromDocument(doc) : null);
}

/// What [RegistrationService.completeRegistration] needs next.
enum RegistrationStep {
  /// The profile and business were created; the workspace opens by itself.
  done,

  /// No invitation waits for this email: the person signs up on their own
  /// and must give their business details first.
  needsBusinessDetails,
}

/// Creates wholesaler accounts.
///
/// Anyone may sign up. An account holds no store, and so no ledger, until
/// the controller approves a store request. A waiting invitation for the
/// verified email is claimed instead, which copies the details the
/// controller entered.
class RegistrationService {
  RegistrationService({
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
      throw RegistrationFailure(L10n.current.svcEmailInvalid);
    }

    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw RegistrationFailure(authenticationErrorMessage(
        error,
        fallback: L10n.current.svcCreateAccountFailed,
      ));
    }

    final user = credential.user;
    if (user == null) {
      throw RegistrationFailure(L10n.current.svcAccountNotCreated);
    }

    try {
      await user.sendEmailVerification();
    } catch (_) {
      // Account creation has already succeeded. A transient mail failure must
      // not delete the account; the signed-in user can resend from verification.
      throw VerificationEmailNotSent(L10n.current.svcVerificationEmailNotSent);
    }
  }

  /// Sends another verification message for an unfinished sign-up.
  ///
  /// Returns false, having sent nothing, when the address turns out to be
  /// verified already, so the screen can say so rather than claim that an
  /// email went out.
  Future<bool> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RegistrationFailure(L10n.current.svcSignInToVerify);
    }
    try {
      // Fresh token before reload, for the reason given in
      // [_requireVerifiedUser]: reload can open the workspace at once.
      await user.getIdToken(true);
      await user.reload();
      final refreshed = _auth.currentUser;
      if (refreshed == null) {
        throw RegistrationFailure(L10n.current.svcSignInToVerify);
      }
      if (refreshed.emailVerified) return false;
      await refreshed.sendEmailVerification();
      return true;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'too-many-requests') {
        throw RegistrationFailure(L10n.current.svcTooManyVerificationEmails);
      }
      throw RegistrationFailure(
        authenticationErrorMessage(
          error,
          fallback: L10n.current.svcResendVerificationFailed,
        ),
      );
    }
  }

  /// Refreshes Firebase Auth and proves that the current user controls the
  /// inbox. Existing accounts use this without registering again; new
  /// accounts continue into [completeRegistration].
  Future<void> refreshEmailVerification() async {
    await _requireVerifiedUser();
  }

  /// Finishes a sign-up once Firebase confirms the email address.
  ///
  /// A waiting invitation for the address is claimed, with the details the
  /// controller entered. Without one, nothing is written and the caller asks
  /// for the business details, then calls [completeSelfRegistration].
  ///
  /// Writing only after verification prevents someone from reserving an
  /// address, or claiming its invitation, before its owner clicks the link.
  Future<RegistrationStep> completeRegistration() async {
    final user = await _requireVerifiedUser();
    final normalizedEmail = _normalizeEmail(user.email ?? '');
    if (normalizedEmail.isEmpty) {
      throw RegistrationFailure(L10n.current.svcNoEmailForAccount);
    }

    try {
      final inviteRef =
          _firestore.collection('wholesalerInvites').doc(normalizedEmail);
      final inviteSnapshot = await inviteRef.get();
      if (!inviteSnapshot.exists ||
          !WholesalerInvite.fromDocument(inviteSnapshot).isWaiting) {
        return RegistrationStep.needsBusinessDetails;
      }
      final invite = WholesalerInvite.fromDocument(inviteSnapshot);

      final now = FieldValue.serverTimestamp();
      final batch = _firestore.batch();
      _addAccount(
        batch,
        uid: user.uid,
        email: normalizedEmail,
        businessName: invite.businessName,
        ownerName: invite.ownerName,
        phone: invite.phone,
        createdBy: invite.createdBy,
      );
      batch.update(inviteRef, {
        'status': 'registered',
        'claimedBy': user.uid,
        'registeredAt': now,
        'updatedAt': now,
      });
      await batch.commit();
      return RegistrationStep.done;
    } on FirebaseException catch (error) {
      throw RegistrationFailure(
        error.code == 'permission-denied'
            ? L10n.current.svcInvitationNotAllowed
            : L10n.current.svcInvitationFailed,
      );
    }
  }

  /// Opens an account for someone who signed up without an invitation.
  ///
  /// The account is active at once but has no store; the workspace asks for
  /// a store request, which the controller reviews.
  Future<void> completeSelfRegistration({
    required String businessName,
    required String ownerName,
    required String phone,
  }) async {
    final user = await _requireVerifiedUser();
    final normalizedEmail = _normalizeEmail(user.email ?? '');
    if (normalizedEmail.isEmpty) {
      throw RegistrationFailure(L10n.current.svcNoEmailForAccount);
    }
    try {
      final batch = _firestore.batch();
      _addAccount(
        batch,
        uid: user.uid,
        email: normalizedEmail,
        businessName: businessName.trim(),
        ownerName: ownerName.trim(),
        phone: phone.trim(),
        createdBy: user.uid,
      );
      await batch.commit();
    } on FirebaseException catch (error) {
      throw RegistrationFailure(
        error.code == 'permission-denied'
            ? L10n.current.svcSignUpNotAllowed
            : L10n.current.svcSignUpFailed,
      );
    }
  }

  /// The profile and business of a new, active wholesaler account.
  void _addAccount(
    WriteBatch batch, {
    required String uid,
    required String email,
    required String businessName,
    required String ownerName,
    required String phone,
    required String createdBy,
  }) {
    final now = FieldValue.serverTimestamp();
    batch.set(_firestore.collection('users').doc(uid), {
      'email': email,
      'displayName': ownerName,
      'role': 'wholesaler',
      'active': true,
      'status': 'active',
      'businessId': uid,
      'createdAt': now,
      'updatedAt': now,
    });
    batch.set(_firestore.collection('businesses').doc(uid), {
      'businessName': businessName,
      'ownerName': ownerName,
      'email': email,
      'phone': phone,
      'status': 'active',
      'createdBy': createdBy,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<User> _requireVerifiedUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw RegistrationFailure(L10n.current.svcSignInToVerify);
    }
    try {
      // Firestore rules read `email_verified` from the ID token, so a
      // just-verified address needs a fresh one. It is fetched *before*
      // reload: reload makes `userChanges` emit a verified user, which opens
      // the workspace straight away, and listeners started with the old token
      // would be refused and stay closed.
      await user.getIdToken(true);
      await user.reload();
      final refreshed = _auth.currentUser;
      if (refreshed == null) {
        throw RegistrationFailure(L10n.current.svcSignInToVerify);
      }
      if (!refreshed.emailVerified) {
        throw RegistrationFailure(L10n.current.svcEmailNotVerified);
      }
      return refreshed;
    } on FirebaseAuthException catch (error) {
      throw RegistrationFailure(
        authenticationErrorMessage(
          error,
          fallback: L10n.current.svcVerificationCheckFailed,
        ),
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

/// The account was created and is signed in, but its verification email did
/// not go out. Registering again would only report that the email is taken;
/// the way forward is resending from the verification screen.
class VerificationEmailNotSent extends RegistrationFailure {
  const VerificationEmailNotSent(super.message);
}

class FirestoreService {
  FirestoreService({
    required this.ownerId,
    FirebaseFirestore? firestore,
    this.ackTimeout = const Duration(seconds: 8),
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String ownerId;
  final FirebaseFirestore _firestore;
  final StreamController<Object> _lateWriteErrors =
      StreamController<Object>.broadcast();

  /// How long to wait for the server to confirm a write before reporting it as
  /// [WriteOutcome.pending]. Long enough for a slow mobile connection, short
  /// enough that the user is not left without any feedback.
  final Duration ackTimeout;

  /// A queued write that timed out locally and was later rejected by the
  /// server. The UI listens to this for the lifetime of the workspace so a
  /// permission or validation rollback never happens silently.
  Stream<Object> get lateWriteErrors => _lateWriteErrors.stream;

  /// Store-link writes per batch. Firestore rules may look up at most 20
  /// documents per batched write and each new link costs two (its store and
  /// its customer), so larger store sets are split. The first batch always
  /// carries the customer write, so a customer never exists without links.
  static const linkWritesPerBatch = 8;

  Future<WriteOutcome> _commitWithLinks(
    void Function(WriteBatch batch) customerWrite,
    List<void Function(WriteBatch batch)> linkWrites,
  ) {
    final chunks = chunked(linkWrites, linkWritesPerBatch);
    final commits = <Future<void>>[];
    for (var i = 0; i < chunks.length || i == 0; i++) {
      final batch = _firestore.batch();
      if (i == 0) customerWrite(batch);
      if (i < chunks.length) {
        for (final write in chunks[i]) {
          write(batch);
        }
      }
      // Firestore applies queued batches in order, so later chunks always
      // see the customer created by the first one.
      commits.add(batch.commit());
    }
    return _acknowledge(
      commits.length == 1 ? commits.single : Future.wait(commits),
    );
  }

  Future<WriteOutcome> _acknowledge(Future<void> write) => acknowledgeWrite(
        write,
        timeout: ackTimeout,
        onLateError: (error, _) {
          if (!_lateWriteErrors.isClosed) _lateWriteErrors.add(error);
        },
      );

  void dispose() {
    unawaited(_lateWriteErrors.close());
  }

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

  /// Every customer under this wholesaler, newest first.
  ///
  /// Sorted in memory rather than with `orderBy('createdAt')`: Firestore
  /// leaves documents without the ordered field out of such a query, so a
  /// customer saved before write times were recorded would vanish — and their
  /// store accounts and dues with them.
  Stream<List<Customer>> watchCustomers() => _customers
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((snapshot) => newestCreatedFirst(snapshot.docs)
          .map(Customer.fromDocument)
          .toList());

  /// Every ledger entry under this wholesaler, newest first.
  ///
  /// No `orderBy('createdAt')` for the same reason as [watchCustomers]: a
  /// legacy entry without a write time would silently drop out of every
  /// balance. [LedgerTransaction.byNewest] already orders them in memory.
  Stream<List<LedgerTransaction>> watchTransactions() => _transactions
          .where('ownerId', isEqualTo: ownerId)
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
  Stream<List<Store>> watchStores() =>
      _stores.where('ownerId', isEqualTo: ownerId).snapshots().map((snapshot) {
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
  Stream<List<StoreCustomer>> watchStoreCustomers() =>
      _storeCustomers.where('ownerId', isEqualTo: ownerId).snapshots().map(
          (snapshot) => snapshot.docs.map(StoreCustomer.fromDocument).toList());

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
  ///
  /// The request moves this wholesaler's slot onto itself in the same batch;
  /// the rules refuse that while an earlier request is still pending.
  Future<WriteOutcome> createStoreRequest(StoreRequest request) {
    final requestRef = _storeRequests.doc();
    final batch = _firestore.batch()
      ..set(requestRef, request.toCreateMap(ownerId: ownerId))
      ..set(_firestore.collection('storeRequestSlots').doc(ownerId), {
        'requestId': requestRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    return _acknowledge(batch.commit());
  }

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
  /// The customer and its first [linkWritesPerBatch] links go in one batch,
  /// so a customer can never exist without a store link that makes them
  /// reachable, nor a link without its customer. Larger store sets continue
  /// in follow-up batches to stay inside the rules' document-lookup limit.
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
    for (final account in accounts) {
      _requireMoney(account.openingBalance, 'openingBalance', allowZero: true);
    }
    final customerRef = _customers.doc();
    return _commitWithLinks(
      (batch) => batch.set(customerRef, customer.toCreateMap(ownerId: ownerId)),
      [
        for (final account in accounts)
          (batch) {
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
          },
      ],
    );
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
    if (account.customerId != customer.id) {
      throw ArgumentError('The store account belongs to a different customer.');
    }
    final batch = _firestore.batch();
    batch.update(_customers.doc(customer.id), customer.toUpdateMap());
    batch.update(_storeCustomers.doc(account.id), account.toUpdateMap());
    return _acknowledge(batch.commit());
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

  /// Saves the terms agreed with a customer at one store: the credit limit
  /// (0 for none) and the day they promised to pay (null for none).
  ///
  /// Only these two fields are written, so terms set on one phone and an
  /// opening balance corrected on another never overwrite each other.
  /// Needs the rules that know these fields; older rules refuse the write.
  Future<WriteOutcome> updateAccountTerms(StoreCustomer account) {
    _requireLinkIdentity(account);
    _requireMoney(account.creditLimit, 'creditLimit', allowZero: true);
    return _acknowledge(
      _storeCustomers.doc(account.id).update(account.toTermsMap()),
    );
  }

  /// Saves a customer's shared profile and their whole set of store accounts.
  ///
  /// The store picker and the profile are one form, so they commit together
  /// in one batch for up to [linkWritesPerBatch] store changes; larger sets
  /// continue in follow-up batches to stay inside the rules' lookup limit.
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
    for (final account in [...existingById.values, ...desiredById.values]) {
      if (account.customerId != customer.id) {
        throw ArgumentError(
            'The store account belongs to a different customer.');
      }
    }
    final linkWrites = <void Function(WriteBatch)>[];
    for (final account in desiredById.values) {
      _requireLinkIdentity(account);
      final ref = _storeCustomers.doc(account.id);
      if (existingById.containsKey(account.id)) {
        linkWrites.add((batch) => batch.update(ref, account.toUpdateMap()));
      } else {
        linkWrites.add(
          (batch) => batch.set(ref, account.toCreateMap(ownerId: ownerId)),
        );
      }
    }
    for (final account in existingById.values) {
      if (desiredById.containsKey(account.id) || !account.isActive) continue;
      // Only the flag: [existing] is this device's copy, and writing its
      // opening balance and notes back would undo a correction made to them
      // on another phone since.
      linkWrites.add((batch) => batch.update(
            _storeCustomers.doc(account.id),
            {'active': false, 'updatedAt': FieldValue.serverTimestamp()},
          ));
    }
    return _commitWithLinks(
      (batch) => batch.update(
        _customers.doc(customer.id),
        customer.toUpdateMap(),
      ),
      linkWrites,
    );
  }

  void _requireLinkIdentity(StoreCustomer account) {
    if (account.storeId.trim().isEmpty || account.customerId.trim().isEmpty) {
      throw ArgumentError.value(
        account.id,
        'account',
        'A store account needs both a store id and a customer id.',
      );
    }
    _requireMoney(account.openingBalance, 'openingBalance', allowZero: true);
  }

  void _requireMoney(double amount, String field, {bool allowZero = false}) {
    if (!amount.isFinite ||
        amount < 0 ||
        (!allowZero && amount == 0) ||
        amount > 100000000 ||
        amount != (amount * 100).round() / 100) {
      throw ArgumentError.value(
        amount,
        field,
        'Use ${allowZero ? 'zero or ' : ''}a positive amount up to '
        '100,000,000 with at most two decimal places.',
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

  Future<WriteOutcome> createTransaction(LedgerTransaction transaction) {
    _requireMoney(transaction.amount, 'amount');
    return _acknowledge(
      _transactions.add(transaction.toCreateMap(ownerId: ownerId)),
    );
  }

  Future<WriteOutcome> updateTransaction(LedgerTransaction transaction) async {
    if (transaction.id.trim().isEmpty) {
      throw ArgumentError.value(
        transaction.id,
        'transaction.id',
        'Transaction id must not be empty.',
      );
    }
    _requireMoney(transaction.amount, 'amount');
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

  /// Every store across all wholesalers. Stores exist only by controller
  /// approval, so this list grows with approvals, not with daily trading.
  Stream<List<Store>> watchAllStores() =>
      _firestore.collection('stores').snapshots().map(
            (snapshot) => snapshot.docs.map(Store.fromDocument).toList(),
          );

  /// Where [loadBusinessFigures] reads a wholesaler's books from.
  @visibleForTesting
  TenantLedgerSource get ledgerSource =>
      FirestoreTenantLedgerSource(_firestore);

  /// One wholesaler's customers, entries, sales and dues across their active
  /// stores, read once on request instead of kept live.
  ///
  /// The controller never listens to `customers`, `storeCustomers` or
  /// `transactions` across every tenant: on the free Spark plan's 50,000 daily
  /// reads, re-reading every ledger on each dashboard open would soon lock all
  /// wholesalers out. See [computeBusinessFigures] for what one call reads.
  Future<BusinessFigures> loadBusinessFigures({
    required String ownerId,
    required Iterable<Store> stores,
  }) =>
      computeBusinessFigures(
        source: ledgerSource,
        ownerId: ownerId,
        stores: stores,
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
      throw ControllerFailure(L10n.current.svcControllerLoginRequired);
    }
    if (!request.isPending) {
      throw ControllerFailure(L10n.current.svcRequestAlreadyReviewed);
    }
    if (request.ownerId.trim().isEmpty) {
      throw ControllerFailure(L10n.current.svcRequestNoWholesaler);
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
        friendlyWriteError(error, L10n.current.svcApproveRequestFailed),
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
      throw ControllerFailure(L10n.current.svcControllerLoginRequired);
    }
    if (!request.isPending) {
      throw ControllerFailure(L10n.current.svcRequestAlreadyReviewed);
    }
    final trimmed = reason.trim();
    if (trimmed.length > 500) {
      throw ControllerFailure(L10n.current.svcReasonTooLong);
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
        friendlyWriteError(error, L10n.current.svcRejectRequestFailed),
      );
    }
  }

  /// Suspends or reactivates a single store.
  ///
  /// A suspended store stays readable so the wholesaler keeps sight of what
  /// each customer still owes it; the rules block every write.
  Future<void> setStoreStatus(String storeId, StoreStatus status) async {
    if (status == StoreStatus.pending) {
      throw ControllerFailure(L10n.current.svcChooseActiveOrSuspended);
    }
    try {
      await _firestore.collection('stores').doc(storeId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ControllerFailure(
        friendlyWriteError(error, L10n.current.svcStoreStatusFailed),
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
      throw ControllerFailure(L10n.current.svcEmailWithoutSlash);
    }
    if (normalizedEmail.length > 254) {
      throw ControllerFailure(L10n.current.svcEmailTooLong);
    }
    if (normalizedBusiness.isEmpty || normalizedBusiness.length > 160) {
      throw ControllerFailure(L10n.current.svcBusinessNameLength);
    }
    if (normalizedOwner.isEmpty || normalizedOwner.length > 120) {
      throw ControllerFailure(L10n.current.svcOwnerNameLength);
    }
    if (normalizedPhone.length < 7 || normalizedPhone.length > 32) {
      throw ControllerFailure(L10n.current.svcPhoneLength);
    }
    final controllerUid = _auth.currentUser?.uid;
    if (controllerUid == null) {
      throw ControllerFailure(L10n.current.svcControllerLoginRequired);
    }

    try {
      final inviteRef =
          _firestore.collection('wholesalerInvites').doc(normalizedEmail);
      final existingInvite = await inviteRef.get();
      if (existingInvite.exists &&
          (existingInvite.data()?['status'] as String? ?? '') != 'cancelled') {
        throw ControllerFailure(L10n.current.svcInvitationExists);
      }

      final existingBusiness = await _firestore
          .collection('businesses')
          .where('email', isEqualTo: normalizedEmail)
          .limit(1)
          .get();
      if (existingBusiness.docs.isNotEmpty) {
        throw ControllerFailure(L10n.current.svcWholesalerExists);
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
        friendlyWriteError(error, L10n.current.svcCreateInviteFailed),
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
        friendlyWriteError(error, L10n.current.svcCancelInviteFailed),
      );
    }
  }

  Future<void> updateWholesaler({
    required String uid,
    required String businessName,
    required String ownerName,
    required String phone,
  }) async {
    final normalizedBusiness = businessName.trim();
    final normalizedOwner = ownerName.trim();
    final normalizedPhone = phone.trim();
    if (uid.trim().isEmpty) {
      throw ControllerFailure(L10n.current.svcWholesalerIdMissing);
    }
    if (normalizedBusiness.isEmpty || normalizedBusiness.length > 160) {
      throw ControllerFailure(L10n.current.svcBusinessNameLength);
    }
    if (normalizedOwner.isEmpty || normalizedOwner.length > 120) {
      throw ControllerFailure(L10n.current.svcOwnerNameLength);
    }
    if (normalizedPhone.length < 7 || normalizedPhone.length > 32) {
      throw ControllerFailure(L10n.current.svcPhoneLength);
    }

    final batch = _firestore.batch();
    batch.update(_firestore.collection('businesses').doc(uid), {
      'businessName': normalizedBusiness,
      'ownerName': normalizedOwner,
      'phone': normalizedPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('users').doc(uid), {
      'displayName': normalizedOwner,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      throw ControllerFailure(
          friendlyWriteError(error, L10n.current.svcUpdateWholesalerFailed));
    }
  }

  Future<void> setWholesalerStatus(
    String uid,
    BusinessStatus status,
  ) async {
    if (status == BusinessStatus.pending) {
      throw ControllerFailure(L10n.current.svcChooseActiveOrSuspended);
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
        friendlyWriteError(error, L10n.current.svcAccountStatusFailed),
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: _normalizeEmail(email));
    } on FirebaseAuthException catch (error) {
      if (kDebugMode) debugPrint('Password reset failed: $error');
      // Auth codes are not write codes: map them with the sign-in messages,
      // except "user not found", whose sign-in wording ("incorrect username
      // or password") would mislead a controller who typed no password.
      throw ControllerFailure(
        error.code == 'user-not-found'
            ? L10n.current.svcPasswordResetFailed
            : authenticationErrorMessage(
                error,
                fallback: L10n.current.svcPasswordResetFailed,
              ),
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
