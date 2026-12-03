import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/business_figures.dart';
import 'package:wholesalemate/models.dart';

/// Serves one database's worth of documents the way Firestore would answer
/// the controller's owner-scoped queries, and records what was asked.
class _FakeSource implements TenantLedgerSource {
  _FakeSource({
    required this.allCustomers,
    required this.allAccounts,
    required this.allEntries,
  });

  final List<Customer> allCustomers;
  final List<StoreCustomer> allAccounts;
  final List<LedgerTransaction> allEntries;
  final calls = <String>[];

  @override
  Future<List<Customer>> customers(String ownerId) async {
    calls.add('customers');
    return allCustomers.where((item) => item.ownerId == ownerId).toList();
  }

  @override
  Future<List<StoreCustomer>> accounts(String ownerId) async {
    calls.add('accounts');
    return allAccounts.where((item) => item.ownerId == ownerId).toList();
  }

  @override
  Future<int> transactionCount(String ownerId) async {
    calls.add('count');
    return allEntries.where((item) => item.ownerId == ownerId).length;
  }

  @override
  Future<List<LedgerTransaction>> transactions(String ownerId) async {
    calls.add('transactions');
    return allEntries.where((item) => item.ownerId == ownerId).toList();
  }

  @override
  Future<AccountEntryTotals> accountTotals(
    String ownerId,
    StoreCustomer account,
  ) async {
    calls.add('totals:${account.id}');
    final entries = allEntries.where((item) =>
        item.ownerId == ownerId &&
        item.storeId == account.storeId &&
        item.customerId == account.customerId);
    // Firestore adds doubles, remainders included; the real source rounds
    // them with [aggregateAmount] the same way.
    var amount = 0.0;
    var payments = 0.0;
    var paymentCount = 0;
    for (final item in entries) {
      amount += item.amount;
      if (!item.isSell) {
        payments += item.amount;
        paymentCount++;
      }
    }
    return AccountEntryTotals(
      count: entries.length,
      amount: aggregateAmount(amount),
      paymentCount: paymentCount,
      paymentAmount: aggregateAmount(payments),
    );
  }
}

Store _store(String id, String ownerId,
        [StoreStatus status = StoreStatus.active]) =>
    Store(
      id: id,
      ownerId: ownerId,
      storeName: id,
      ownerName: 'Owner',
      location: 'Dhaka',
      phone: '01700000000',
      status: status,
    );

Customer _customer(String id, String ownerId, {bool active = true}) => Customer(
      id: id,
      ownerId: ownerId,
      shopName: id,
      ownerName: 'Owner',
      location: 'Dhaka',
      phone: '01700000000',
      active: active,
    );

StoreCustomer _account(
  String storeId,
  String customerId,
  String ownerId, {
  double opening = 0,
  bool active = true,
}) =>
    StoreCustomer(
      storeId: storeId,
      customerId: customerId,
      ownerId: ownerId,
      openingBalance: opening,
      active: active,
    );

var _nextId = 0;
LedgerTransaction _entry(
  String storeId,
  String customerId,
  double amount, {
  String ownerId = 'w1',
  bool payment = false,
  bool legacy = false,
}) =>
    LedgerTransaction(
      id: 't${_nextId++}',
      ownerId: ownerId,
      storeId: storeId,
      customerId: customerId,
      type: payment ? TransactionType.payment : TransactionType.sell,
      description: '',
      amount: amount,
      date: DateTime(2026, 1, 1),
      // A legacy entry has no createdAt at all.
      createdAt: legacy ? null : DateTime(2026, 1, 1),
    );

/// The figures exactly as the dashboard computed them before, from every
/// tenant's documents held in memory: one combined active-only ledger, split
/// by owner, then one active-only ledger per wholesaler.
({int customers, int entries, double due, double sales}) _previousFigures(
  String ownerId,
  List<Store> stores,
  _FakeSource data,
) {
  final combined = LedgerView(
    stores: stores,
    customers: data.allCustomers,
    accounts: data.allAccounts,
    transactions: data.allEntries,
    activeOnly: true,
  );
  final ledger = LedgerView(
    stores: stores.where((store) => store.ownerId == ownerId),
    customers: combined.customers.where((item) => item.ownerId == ownerId),
    accounts: combined.accounts.where((item) => item.ownerId == ownerId),
    transactions:
        combined.transactions.where((item) => item.ownerId == ownerId),
    activeOnly: true,
  );
  return (
    customers: ledger.customers.length,
    entries: ledger.transactions.length,
    due: ledger.balances.totalDue,
    sales: ledger.totalSales,
  );
}

void _expectSameFigures(
  BusinessFigures figures,
  ({int customers, int entries, double due, double sales}) previous,
) {
  expect(figures.customerCount, previous.customers);
  expect(figures.transactionCount, previous.entries);
  expect(figures.totalDue, previous.due);
  expect(figures.totalSales, previous.sales);
}

void main() {
  // Two wholesalers. w1 has an active and a suspended store, active and
  // deactivated accounts and customers, a customer in advance, legacy
  // entries without createdAt, an entry with no account, and amounts whose
  // binary sum leaves a remainder.
  final stores = [
    _store('s1', 'w1'),
    _store('s2', 'w1'),
    _store('s3', 'w1', StoreStatus.suspended),
    _store('o1', 'w2'),
  ];

  _FakeSource tenantData({int extraSales = 0}) => _FakeSource(
        allCustomers: [
          _customer('c1', 'w1'),
          _customer('c2', 'w1'),
          _customer('c3', 'w1', active: false),
          _customer('c4', 'w1'),
          _customer('c5', 'w1'),
          _customer('x1', 'w2'),
        ],
        allAccounts: [
          _account('s1', 'c1', 'w1', opening: 500),
          _account('s2', 'c1', 'w1'),
          _account('s1', 'c2', 'w1'),
          _account('s1', 'c3', 'w1', opening: 900),
          _account('s1', 'c4', 'w1', active: false, opening: 300),
          _account('s3', 'c5', 'w1', opening: 50),
          _account('o1', 'x1', 'w2', opening: 10000),
        ],
        allEntries: [
          _entry('s1', 'c1', 1200),
          _entry('s1', 'c1', 300, payment: true, legacy: true),
          _entry('s1', 'c1', 0.1),
          _entry('s1', 'c1', 0.2),
          _entry('s1', 'c1', 0.3, payment: true),
          _entry('s2', 'c1', 100, legacy: true),
          _entry('s2', 'c1', 450, payment: true),
          // c2 has paid more than they bought: an advance, so a due of zero.
          _entry('s1', 'c2', 200),
          _entry('s1', 'c2', 700, payment: true),
          // Deactivated customer, deactivated account (still owed), suspended
          // store.
          _entry('s1', 'c3', 4000),
          _entry('s1', 'c4', 800),
          _entry('s3', 'c5', 600),
          // An entry whose account does not exist.
          _entry('s2', 'c2', 999),
          for (var i = 0; i < extraSales; i++) _entry('s1', 'c1', 1.25),
          _entry('o1', 'x1', 5000, ownerId: 'w2'),
        ],
      );

  test(
      'per-account aggregates give the same figures as the full in-memory '
      'ledger, legacy entries and per-account clamping included', () async {
    final data = tenantData(extraSales: 40);
    final figures = await computeBusinessFigures(
      source: data,
      ownerId: 'w1',
      stores: stores,
    );

    _expectSameFigures(figures, _previousFigures('w1', stores, data));
    expect(data.calls, isNot(contains('transactions')));
    // In scope: c1 at s1 and s2, c2 at s1, and c4's deactivated account at
    // s1, whose debt is still owed. Nothing else is queried.
    expect(
      data.calls.where((call) => call.startsWith('totals:')),
      unorderedEquals([
        'totals:s1_c1',
        'totals:s2_c1',
        'totals:s1_c2',
        'totals:s1_c4',
      ]),
    );
    expect(figures.activeStoreIds, {'s1', 's2'});
    expect(figures.customerCount, 3);
    // 500 + 1200 - 300 + 0.1 + 0.2 - 0.3 + 40 x 1.25 at s1, -350 at s2
    // (clamped), -500 for c2 (clamped), 300 + 800 for c4.
    expect(figures.totalDue, 2550);
  });

  test('a short history is fetched instead, with the same figures', () async {
    // Five entries for four accounts in scope: cheaper to fetch than eight
    // aggregate queries.
    final full = tenantData();
    final data = _FakeSource(
      allCustomers: full.allCustomers,
      allAccounts: full.allAccounts,
      allEntries: [...full.allEntries.take(5), full.allEntries.last],
    );
    final figures = await computeBusinessFigures(
      source: data,
      ownerId: 'w1',
      stores: stores,
    );

    _expectSameFigures(figures, _previousFigures('w1', stores, data));
    expect(data.calls, contains('transactions'));
    expect(data.calls.where((call) => call.startsWith('totals:')), isEmpty);
  });

  test('the other tenant is unaffected by w1 data', () async {
    final data = tenantData(extraSales: 40);
    final figures = await computeBusinessFigures(
      source: data,
      ownerId: 'w2',
      stores: stores,
    );
    _expectSameFigures(figures, _previousFigures('w2', stores, data));
    expect(figures.totalDue, 15000);
  });

  test('reads are bounded by accounts, not by the length of the history',
      () async {
    final short = await computeBusinessFigures(
      source: tenantData(extraSales: 40),
      ownerId: 'w1',
      stores: stores,
    );
    final long = await computeBusinessFigures(
      source: tenantData(extraSales: 5000),
      ownerId: 'w1',
      stores: stores,
    );
    // 5 customers + 6 accounts + count + 2 aggregates x 4 accounts.
    expect(short.documentReads, 5 + 6 + 1 + 8);
    // Only what is counted grows, one read per started 1,000 entries: the
    // wholesaler-wide count (5,013 entries) and c1's account at s1 (5,005
    // entries, 2 of them payments).
    expect(long.documentReads, 5 + 6 + 6 + (8 + 1) + 2 + 2);
    expect(long.transactionCount, short.transactionCount + 4960);

    // A fetch is cheaper for a short history and is charged per document.
    final full = tenantData();
    final fetched = await computeBusinessFigures(
      source: _FakeSource(
        allCustomers: full.allCustomers,
        allAccounts: full.allAccounts,
        allEntries: full.allEntries.take(4).toList(),
      ),
      ownerId: 'w1',
      stores: stores,
    );
    expect(fetched.documentReads, 5 + 6 + 1 + 4);
  });

  test('a wholesaler without an active store reads nothing', () async {
    final data = tenantData();
    final figures = await computeBusinessFigures(
      source: data,
      ownerId: 'w1',
      stores: [
        _store('s1', 'w1', StoreStatus.suspended),
        _store('o1', 'w2'),
      ],
    );
    expect(data.calls, isEmpty);
    expect(figures.documentReads, 0);
    expect(figures.totalDue, 0);
    expect(figures.customerCount, 0);
  });

  test('figures go stale when the active stores change', () {
    final figures = BusinessFigures(
      ownerId: 'w1',
      activeStoreIds: const {'s1', 's2'},
      customerCount: 1,
      transactionCount: 1,
      totalDue: 1,
      totalSales: 1,
    );
    expect(figures.coversStores(stores), isTrue);
    expect(
      figures.coversStores([
        _store('s1', 'w1'),
        _store('s2', 'w1', StoreStatus.suspended),
      ]),
      isFalse,
    );
  });

  test('server sums lose their binary remainders', () {
    expect(aggregateAmount(0.1 + 0.2), 0.3);
    expect(aggregateAmount(1200.3 - 0.3 - 1200), 0);
    expect(aggregateAmount(12.3456), 12.3456);
    expect(aggregateAmount(null), 0);
    expect(aggregateAmount(double.nan), 0);
    expect(aggregateAmount(42), 42);
  });
}
