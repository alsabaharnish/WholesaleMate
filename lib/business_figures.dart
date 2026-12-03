import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';

/// The money figures on one wholesaler's card in the controller dashboard.
///
/// They are the same figures a [LedgerView] with `activeOnly: true` gives for
/// that wholesaler: active stores only, and within them every store account
/// of an active customer (a deactivated account's debt is still owed), with
/// every entry of anything left out ignored.
@immutable
class BusinessFigures {
  const BusinessFigures({
    required this.ownerId,
    required this.activeStoreIds,
    required this.customerCount,
    required this.transactionCount,
    required this.totalDue,
    required this.totalSales,
    this.documentReads = 0,
  });

  /// A wholesaler with no active store has nothing to count, and costs no
  /// reads to find that out.
  const BusinessFigures.empty(this.ownerId)
      : activeStoreIds = const <String>{},
        customerCount = 0,
        transactionCount = 0,
        totalDue = 0,
        totalSales = 0,
        documentReads = 0;

  final String ownerId;

  /// The active stores these figures cover. Once the live store list says
  /// otherwise (a store was suspended or approved), they are out of date.
  final Set<String> activeStoreIds;

  /// Distinct customers with at least one account in scope.
  final int customerCount;
  final int transactionCount;
  final double totalDue;
  final double totalSales;

  /// Billed Firestore document reads it took to work these figures out. An
  /// aggregate query bills one read per started 1,000 index entries it
  /// matches, and at least one; a fetch bills one per document, and at least
  /// one when it returns nothing.
  final int documentReads;

  /// Whether these figures still describe [ownerId]'s current active stores.
  bool coversStores(Iterable<Store> stores) => setEquals(
        activeStoreIds,
        activeStoreIdsOf(ownerId, stores),
      );

  static Set<String> activeStoreIdsOf(String ownerId, Iterable<Store> stores) =>
      {
        for (final store in stores)
          if (store.ownerId == ownerId && store.isActive) store.id,
      };
}

/// Totals of one store account's entries, from `count()` and `sum()`
/// aggregate queries rather than the entries themselves.
@immutable
class AccountEntryTotals {
  const AccountEntryTotals({
    required this.count,
    required this.amount,
    required this.paymentCount,
    required this.paymentAmount,
  });

  /// Every entry, sale or payment.
  final int count;

  /// Sum of every entry's amount.
  final double amount;

  /// How many of them are payments. Asked for alongside the sum at no extra
  /// cost, so the reads they took can be told.
  final int paymentCount;

  /// Sum of the payments alone. The app reads any type other than `payment`
  /// as a sale, so sales are everything else rather than `type == 'sell'`.
  final double paymentAmount;

  double get saleAmount => sumMoneyAmounts([amount, -paymentAmount]);
}

/// Reads one wholesaler's books for [computeBusinessFigures].
///
/// No method orders by `createdAt`: a legacy document without it would drop
/// out of the results and out of every total.
abstract class TenantLedgerSource {
  Future<List<Customer>> customers(String ownerId);
  Future<List<StoreCustomer>> accounts(String ownerId);

  /// How many entries the wholesaler has, from one `count()` query.
  Future<int> transactionCount(String ownerId);
  Future<List<LedgerTransaction>> transactions(String ownerId);
  Future<AccountEntryTotals> accountTotals(
    String ownerId,
    StoreCustomer account,
  );
}

/// The Firestore reads behind [TenantLedgerSource]. Every query is scoped to
/// one `ownerId`, the shape the wholesaler's own screens already use.
class FirestoreTenantLedgerSource implements TenantLedgerSource {
  FirestoreTenantLedgerSource(this._firestore);

  final FirebaseFirestore _firestore;

  Query<Map<String, dynamic>> _owned(String collection, String ownerId) =>
      _firestore.collection(collection).where('ownerId', isEqualTo: ownerId);

  @override
  Future<List<Customer>> customers(String ownerId) async =>
      (await _owned('customers', ownerId).get())
          .docs
          .map(Customer.fromDocument)
          .toList();

  @override
  Future<List<StoreCustomer>> accounts(String ownerId) async =>
      (await _owned('storeCustomers', ownerId).get())
          .docs
          .map(StoreCustomer.fromDocument)
          .toList();

  @override
  Future<int> transactionCount(String ownerId) async =>
      (await _owned('transactions', ownerId).count().get()).count ?? 0;

  @override
  Future<List<LedgerTransaction>> transactions(String ownerId) async =>
      (await _owned('transactions', ownerId).get())
          .docs
          .map(LedgerTransaction.fromDocument)
          .toList();

  @override
  Future<AccountEntryTotals> accountTotals(
    String ownerId,
    StoreCustomer account,
  ) async {
    final entries = _owned('transactions', ownerId)
        .where('storeId', isEqualTo: account.storeId)
        .where('customerId', isEqualTo: account.customerId);
    final results = await Future.wait([
      entries.aggregate(count(), sum('amount')).get(),
      entries
          .where('type', isEqualTo: 'payment')
          .aggregate(count(), sum('amount'))
          .get(),
    ]);
    return AccountEntryTotals(
      count: results[0].count ?? 0,
      amount: aggregateAmount(results[0].getSum('amount')),
      paymentCount: results[1].count ?? 0,
      paymentAmount: aggregateAmount(results[1].getSum('amount')),
    );
  }
}

/// A server-side `sum()` as an amount the ledger can add exactly.
///
/// Firestore adds doubles, so a sum such as 0.1 + 0.2 arrives as
/// 0.30000000000000004. Rounding to four places removes that noise — far
/// below the two places the rules allow — so a fully paid account still
/// clamps to a due of exactly zero.
double aggregateAmount(num? value) {
  if (value == null || !value.isFinite) return 0;
  return double.parse(value.toStringAsFixed(4));
}

/// How many aggregate queries [computeBusinessFigures] runs at once.
const int figureQueryConcurrency = 10;

/// Works out [ownerId]'s [BusinessFigures] while reading as little as it can.
///
/// The figures need each customer's active flag and each store account's
/// opening balance and active flag, so `customers` and `storeCustomers` are
/// read in full for this wholesaler (C + A reads). Entries only feed sums and
/// counts, but the due is clamped at zero per store account, so it cannot be
/// one wholesaler-wide `sum()`. One `count()` (⌈T/1000⌉ reads, at least 1)
/// decides which way is cheaper:
///
/// * T ≤ 2 × accounts in scope: fetch the entries (T reads).
/// * Otherwise: two aggregate queries per account in scope (count and sum of
///   every entry, and of payments), 2 reads per account until one account
///   passes 1,000 entries, however long the history grows.
///
/// So one call reads C + A + ⌈T/1000⌉ + min(T, ~2 × accounts in scope), and
/// nothing at all for a wholesaler without an active store.
Future<BusinessFigures> computeBusinessFigures({
  required TenantLedgerSource source,
  required String ownerId,
  required Iterable<Store> stores,
}) async {
  final ownStores = [
    for (final store in stores)
      if (store.ownerId == ownerId) store,
  ];
  final activeStoreIds = BusinessFigures.activeStoreIdsOf(ownerId, ownStores);
  if (activeStoreIds.isEmpty) return BusinessFigures.empty(ownerId);

  final (customers, accounts, entryCount) = await (
    source.customers(ownerId),
    source.accounts(ownerId),
    source.transactionCount(ownerId),
  ).wait;
  var reads = _fetchReads(customers.length) +
      _fetchReads(accounts.length) +
      _aggregateReads(entryCount);

  // Which accounts are in scope depends only on stores, accounts and
  // customers, never on entries.
  final scope = LedgerView(
    stores: ownStores,
    customers: customers,
    accounts: accounts,
    transactions: const <LedgerTransaction>[],
    activeOnly: true,
  );

  BusinessFigures figures(LedgerView ledger, int transactionCount) =>
      BusinessFigures(
        ownerId: ownerId,
        activeStoreIds: activeStoreIds,
        customerCount: ledger.customers.length,
        transactionCount: transactionCount,
        totalDue: ledger.balances.totalDue,
        totalSales: ledger.totalSales,
        documentReads: reads,
      );

  if (scope.accounts.isEmpty || entryCount == 0) {
    return figures(scope, 0);
  }

  if (entryCount <= 2 * scope.accounts.length) {
    final entries = await source.transactions(ownerId);
    reads += _fetchReads(entries.length);
    final ledger = LedgerView(
      stores: ownStores,
      customers: customers,
      accounts: accounts,
      transactions: entries,
      activeOnly: true,
    );
    return figures(ledger, ledger.transactions.length);
  }

  final totals = <StoreCustomer, AccountEntryTotals>{};
  final inScope = scope.accounts;
  for (var start = 0; start < inScope.length; start += figureQueryConcurrency) {
    final batch = inScope.sublist(
      start,
      (start + figureQueryConcurrency).clamp(0, inScope.length),
    );
    final results = await Future.wait(
      batch.map((account) => source.accountTotals(ownerId, account)),
    );
    for (var i = 0; i < batch.length; i++) {
      totals[batch[i]] = results[i];
    }
  }

  // Each account's entries collapse into one sale and one payment carrying
  // their sums, so the ledger clamps every account's due exactly as it would
  // with the entries themselves.
  final epoch = DateTime.utc(1970);
  final summaries = <LedgerTransaction>[];
  var transactionCount = 0;
  totals.forEach((account, total) {
    transactionCount += total.count;
    reads += _aggregateReads(total.count) + _aggregateReads(total.paymentCount);
    summaries
      ..add(LedgerTransaction(
        id: 'sales:${account.id}',
        ownerId: ownerId,
        storeId: account.storeId,
        customerId: account.customerId,
        type: TransactionType.sell,
        description: '',
        amount: total.saleAmount,
        date: epoch,
      ))
      ..add(LedgerTransaction(
        id: 'payments:${account.id}',
        ownerId: ownerId,
        storeId: account.storeId,
        customerId: account.customerId,
        type: TransactionType.payment,
        description: '',
        amount: total.paymentAmount,
        date: epoch,
      ));
  });
  final ledger = LedgerView(
    stores: ownStores,
    customers: customers,
    accounts: accounts,
    transactions: summaries,
    activeOnly: true,
  );
  return figures(ledger, transactionCount);
}

int _fetchReads(int documents) => documents == 0 ? 1 : documents;

int _aggregateReads(int matched) => matched == 0 ? 1 : (matched + 999) ~/ 1000;
