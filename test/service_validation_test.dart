import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

/// Records which documents each batch writes, for checking batch sizes.
class _RecordingFirestore extends Fake implements FirebaseFirestore {
  final batches = <List<String>>[];
  var _autoId = 0;

  @override
  WriteBatch batch() {
    final writes = <String>[];
    batches.add(writes);
    return _RecordingBatch(writes);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _FakeCollection(path, this);
}

// Test-only stand-ins; Firestore marks these @sealed for production code.
// ignore: subtype_of_sealed_class
class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollection(this.path, this.store);

  @override
  final String path;
  final _RecordingFirestore store;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _FakeDocument('$path/${id ?? 'auto-${store._autoId++}'}');
}

// ignore: subtype_of_sealed_class
class _FakeDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocument(this.path);

  @override
  final String path;

  @override
  String get id => path.split('/').last;
}

class _RecordingBatch extends Fake implements WriteBatch {
  _RecordingBatch(this.writes);

  final List<String> writes;

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) =>
      writes.add('set ${document.path}');

  @override
  void update<T>(DocumentReference<T> document, T data) =>
      writes.add('update ${document.path}');

  @override
  Future<void> commit() async {}
}

const _customer = Customer(
  id: 'customer',
  shopName: 'Retailer',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
);

LedgerTransaction _entry(double amount) => LedgerTransaction(
      id: 'entry',
      storeId: 'store',
      customerId: 'customer',
      type: TransactionType.sell,
      description: 'Stock',
      amount: amount,
      date: DateTime(2026, 1, 1),
    );

void main() {
  late FirestoreService service;
  setUp(() {
    service = FirestoreService(ownerId: 'owner', firestore: _UnusedFirestore());
  });
  tearDown(() => service.dispose());

  test('invalid sale amounts are rejected before any Firestore write is queued',
      () async {
    for (final amount in [
      1.005,
      0.001,
      double.nan,
      double.infinity,
      -1.0,
      0.0
    ]) {
      expect(
          () => service.createTransaction(_entry(amount)), throwsArgumentError);
      await expectLater(
          service.updateTransaction(_entry(amount)), throwsArgumentError);
    }
  });

  test('invalid opening balances are rejected before creating customer batches',
      () {
    for (final amount in [1.005, double.nan, double.infinity, -1.0]) {
      expect(
        () => service.createCustomer(_customer, accounts: [
          StoreCustomer(
              storeId: 'store', customerId: '', openingBalance: amount),
        ]),
        throwsArgumentError,
      );
      expect(
        () => service.updateStoreCustomer(StoreCustomer(
          storeId: 'store',
          customerId: 'customer',
          openingBalance: amount,
        )),
        throwsArgumentError,
      );
    }
  });

  test('editing a customer cannot write to another customer account', () {
    const otherAccount = StoreCustomer(storeId: 'store', customerId: 'other');
    expect(
      () => service.updateCustomerWithAccount(_customer, otherAccount),
      throwsArgumentError,
    );
    expect(
      () => service.saveCustomerAndStores(
        _customer,
        desired: [otherAccount],
        existing: [],
      ),
      throwsArgumentError,
    );
  });

  test('chunked keeps order and never exceeds the chunk size', () {
    expect(chunked([1, 2, 3, 4, 5], 2), [
      [1, 2],
      [3, 4],
      [5],
    ]);
    expect(chunked(<int>[], 8), isEmpty);
    expect(() => chunked([1], 0), throwsArgumentError);
  });

  test('a customer in many stores is saved within the rules lookup budget',
      () async {
    final firestore = _RecordingFirestore();
    final bulk = FirestoreService(ownerId: 'owner', firestore: firestore);
    addTearDown(bulk.dispose);
    final accounts = [
      for (var i = 0; i < 17; i++)
        StoreCustomer(storeId: 'store$i', customerId: ''),
    ];

    expect(await bulk.createCustomer(_customer, accounts: accounts),
        WriteOutcome.synced);

    final batches = firestore.batches;
    expect(batches.map((b) => b.length), [9, 8, 1]);
    expect(batches.first.first, startsWith('set customers/'));
    expect(batches.skip(1).expand((b) => b),
        everyElement(startsWith('set storeCustomers/')));
    expect(batches.expand((b) => b).where((w) => w.contains('store16_')),
        hasLength(1));
  });

  test('a small customer edit stays one atomic batch', () async {
    final firestore = _RecordingFirestore();
    final small = FirestoreService(ownerId: 'owner', firestore: firestore);
    addTearDown(small.dispose);

    await small.saveCustomerAndStores(
      _customer,
      desired: const [
        StoreCustomer(storeId: 'a', customerId: 'customer'),
        StoreCustomer(storeId: 'b', customerId: 'customer'),
      ],
      existing: const [
        StoreCustomer(storeId: 'a', customerId: 'customer'),
        StoreCustomer(storeId: 'c', customerId: 'customer'),
      ],
    );

    expect(firestore.batches, [
      [
        'update customers/customer',
        'update storeCustomers/a_customer',
        'set storeCustomers/b_customer',
        'update storeCustomers/c_customer',
      ],
    ]);
  });
}
