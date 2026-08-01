import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> get authChanges => _auth.authStateChanges();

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

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _customers =>
      _firestore.collection('customers');
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore.collection('transactions');

  Stream<List<Customer>> watchCustomers() => _customers
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Customer.fromDocument).toList());

  Stream<List<LedgerTransaction>> watchTransactions() => _transactions
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(LedgerTransaction.fromDocument).toList(),
      );

  Future<void> createCustomer(Customer customer) async {
    await _customers.add(customer.toCreateMap());
  }

  Future<void> updateCustomer(Customer customer) async {
    await _customers.doc(customer.id).update(customer.toUpdateMap());
  }

  Future<void> createTransaction(LedgerTransaction transaction) async {
    await _transactions.add(transaction.toCreateMap());
  }
}

