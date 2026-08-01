import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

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

class FirestoreService {
  FirestoreService({
    required this.ownerId,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String ownerId;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _customers =>
      _firestore.collection('customers');
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('transactions');

  Stream<List<Customer>> watchCustomers() => _customers
      .where('ownerId', isEqualTo: ownerId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Customer.fromDocument).toList());

  Stream<List<LedgerTransaction>> watchTransactions() => _transactions
      .where('ownerId', isEqualTo: ownerId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(LedgerTransaction.fromDocument).toList(),
      );

  Future<void> createCustomer(Customer customer) async {
    await _customers.add(customer.toCreateMap(ownerId: ownerId));
  }

  Future<void> updateCustomer(Customer customer) async {
    await _customers.doc(customer.id).update(customer.toUpdateMap());
  }

  Future<void> createTransaction(LedgerTransaction transaction) async {
    await _transactions.add(transaction.toCreateMap(ownerId: ownerId));
  }
}

class SystemControllerService {
  SystemControllerService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'asia-south1');

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  Stream<List<BusinessAccount>> watchBusinesses() => _firestore
      .collection('businesses')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(BusinessAccount.fromDocument).toList(),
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
      .map(
        (snapshot) =>
            snapshot.docs.map(LedgerTransaction.fromDocument).toList(),
      );

  Future<String> createWholesaler({
    required String businessName,
    required String ownerName,
    required String email,
    required String phone,
    required String temporaryPassword,
  }) async {
    try {
      final callable = _functions.httpsCallable('createWholesaler');
      final result = await callable.call(<String, dynamic>{
        'businessName': businessName.trim(),
        'ownerName': ownerName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'temporaryPassword': temporaryPassword,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      return data['uid'] as String? ?? '';
    } on FirebaseFunctionsException catch (error) {
      throw ControllerFailure(error.message ?? 'Could not create wholesaler.');
    }
  }

  Future<void> updateWholesaler({
    required String uid,
    required String businessName,
    required String ownerName,
    required String email,
    required String phone,
  }) async {
    try {
      final callable = _functions.httpsCallable('updateWholesalerProfile');
      await callable.call(<String, dynamic>{
        'uid': uid,
        'businessName': businessName.trim(),
        'ownerName': ownerName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
      });
    } on FirebaseFunctionsException catch (error) {
      throw ControllerFailure(error.message ?? 'Could not update wholesaler.');
    }
  }

  Future<void> setWholesalerStatus(
    String uid,
    BusinessStatus status,
  ) async {
    try {
      final callable = _functions.httpsCallable('setWholesalerStatus');
      await callable.call(<String, dynamic>{
        'uid': uid,
        'status': status.name,
      });
    } on FirebaseFunctionsException catch (error) {
      throw ControllerFailure(error.message ?? 'Could not update account status.');
    }
  }

  Future<void> setTemporaryPassword(String uid, String password) async {
    try {
      final callable = _functions.httpsCallable('setWholesalerPassword');
      await callable.call(<String, dynamic>{
        'uid': uid,
        'temporaryPassword': password,
      });
    } on FirebaseFunctionsException catch (error) {
      throw ControllerFailure(error.message ?? 'Could not change the password.');
    }
  }
}

class ControllerFailure implements Exception {
  const ControllerFailure(this.message);
  final String message;
  @override
  String toString() => message;
}
