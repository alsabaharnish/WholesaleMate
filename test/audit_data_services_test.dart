// Test-only stand-ins; Firestore marks these classes @sealed for apps.
// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';

class _Metadata extends Fake implements SnapshotMetadata {
  _Metadata({this.hasPendingWrites = false});

  @override
  final bool hasPendingWrites;

  @override
  bool get isFromCache => false;
}

class _Doc extends Fake implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _Doc(this.id, this._data, {bool pending = false})
      : metadata = _Metadata(hasPendingWrites: pending);

  @override
  final String id;
  final Map<String, dynamic> _data;

  @override
  final SnapshotMetadata metadata;

  @override
  Map<String, dynamic> data() => _data;
}

class _Snapshot extends Fake implements QuerySnapshot<Map<String, dynamic>> {
  _Snapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
}

/// A collection that records the query built on it and serves [docs].
class _QueryRecorder extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _QueryRecorder(this.path, this.store);

  @override
  final String path;
  final _Firestore store;
  final calls = <String>[];

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _DocRef('$path/${id ?? 'auto'}');

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) =>
      Stream.value(_Snapshot(store.docs[path] ?? const []));

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) =>
      Future.value(_Snapshot(store.docs[path] ?? const []));

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName
        .toString()
        .replaceAll('Symbol("', '')
        .replaceAll('")', '');
    if (name == 'where' || name == 'orderBy') {
      calls.add(name);
      return this;
    }
    return super.noSuchMethod(invocation);
  }
}

class _DocRef extends Fake implements DocumentReference<Map<String, dynamic>> {
  _DocRef(this.path);

  @override
  final String path;

  @override
  String get id => path.split('/').last;
}

class _Batch extends Fake implements WriteBatch {
  _Batch(this.store);
  final _Firestore store;

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) =>
      store.writes.add(('set', document.path, data as Map<String, dynamic>));

  @override
  void update<T>(DocumentReference<T> document, T data) =>
      store.writes.add(('update', document.path, data as Map<String, dynamic>));

  @override
  Future<void> commit() async {}
}

class _Firestore extends Fake implements FirebaseFirestore {
  final docs = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
  final collections = <String, _QueryRecorder>{};
  final writes = <(String, String, Map<String, dynamic>)>[];

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      collections.putIfAbsent(path, () => _QueryRecorder(path, this));

  @override
  WriteBatch batch() => _Batch(this);
}

const _customer = Customer(
  id: 'customer',
  shopName: 'Retailer',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
);

Map<String, dynamic> _entry({Object? createdAt, double amount = 100}) => {
      'ownerId': 'owner',
      'storeId': 'store',
      'customerId': 'customer',
      'type': 'sell',
      'description': 'Stock',
      'amount': amount,
      'date': Timestamp.fromDate(DateTime(2026, 1, 1)),
      'paymentMethod': '',
      if (createdAt != null) 'createdAt': createdAt,
    };

void main() {
  test(
      'ledger and customer listeners do not order by createdAt, which would '
      'drop legacy documents without it from every balance', () async {
    final firestore = _Firestore();
    firestore.docs['transactions'] = [
      _Doc('new', _entry(createdAt: Timestamp.fromDate(DateTime(2026, 2, 1)))),
      _Doc('legacy', _entry(amount: 250)),
    ];
    final service = FirestoreService(ownerId: 'owner', firestore: firestore);
    addTearDown(service.dispose);

    final entries = await service.watchTransactions().first;
    expect(entries.map((e) => e.id), ['new', 'legacy']);
    await service.watchCustomers().first;
    expect(firestore.collections['transactions']!.calls, ['where']);
    expect(firestore.collections['customers']!.calls, ['where']);

    // The controller's one-shot reads of a wholesaler's books keep legacy
    // entries too, and never order by createdAt.
    final source =
        SystemControllerService(firestore: firestore, auth: _NoAuth())
            .ledgerSource;
    final fetched = await source.transactions('owner');
    expect(fetched.map((e) => e.id), unorderedEquals(['new', 'legacy']));
    await source.customers('owner');
    await source.accounts('owner');
    expect(firestore.collections['transactions']!.calls, ['where', 'where']);
    expect(firestore.collections['customers']!.calls, ['where', 'where']);
    expect(firestore.collections['storeCustomers']!.calls, ['where']);
  });

  test('customers stay newest first, with unsaved ones on top and legacy last',
      () async {
    final firestore = _Firestore();
    Map<String, dynamic> customer([Timestamp? createdAt]) => {
          'ownerId': 'owner',
          'shopName': 'Shop',
          if (createdAt != null) 'createdAt': createdAt,
        };
    firestore.docs['customers'] = [
      _Doc('legacy', customer()),
      _Doc('old', customer(Timestamp.fromDate(DateTime(2025, 1, 1)))),
      _Doc('just-added', customer(), pending: true),
      _Doc('recent', customer(Timestamp.fromDate(DateTime(2026, 1, 1)))),
    ];
    final service = FirestoreService(ownerId: 'owner', firestore: firestore);
    addTearDown(service.dispose);

    final customers = await service.watchCustomers().first;
    expect(
      customers.map((c) => c.id),
      ['just-added', 'recent', 'old', 'legacy'],
    );
  });

  test(
      'removing a customer from a store writes only the active flag, never '
      "this device's stale opening balance or notes", () async {
    final firestore = _Firestore();
    final service = FirestoreService(ownerId: 'owner', firestore: firestore);
    addTearDown(service.dispose);

    const kept = StoreCustomer(
      storeId: 'a',
      customerId: 'customer',
      openingBalance: 100,
    );
    const removed = StoreCustomer(
      storeId: 'b',
      customerId: 'customer',
      openingBalance: 500,
      notes: 'old note',
    );
    final outcome = await service.saveCustomerAndStores(
      _customer,
      desired: [kept],
      existing: [kept, removed],
    );
    expect(outcome, WriteOutcome.synced);

    final deactivation = firestore.writes
        .singleWhere((write) => write.$2 == 'storeCustomers/${removed.id}');
    expect(deactivation.$1, 'update');
    expect(deactivation.$3.keys, unorderedEquals(['active', 'updatedAt']));
    expect(deactivation.$3['active'], isFalse);
  });
}

class _NoAuth extends Fake implements FirebaseAuth {}
