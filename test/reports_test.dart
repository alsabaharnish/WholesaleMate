import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';

const _glass = Store(
  id: 'glass',
  storeName: 'Khan Glass',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _musical = Store(
  id: 'musical',
  storeName: 'Khan Musical',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);

Customer _customer(String id, {bool active = true}) => Customer(
      id: id,
      ownerId: 'owner',
      shopName: 'Shop $id',
      ownerName: 'Owner $id',
      location: 'Dhaka',
      phone: '01700000000',
      active: active,
    );

LedgerTransaction _entry(
  String id,
  String customerId,
  TransactionType type,
  double amount,
  DateTime date, {
  String storeId = 'glass',
  String method = '',
}) =>
    LedgerTransaction(
      id: id,
      storeId: storeId,
      customerId: customerId,
      type: type,
      description: 'Entry',
      amount: amount,
      date: date,
      paymentMethod: method,
    );

LedgerReport _report({
  required DayRange range,
  required List<LedgerTransaction> entries,
  List<Customer>? customers,
  List<StoreCustomer>? accounts,
  DateTime? now,
}) {
  final people = customers ?? [_customer('a'), _customer('b')];
  final links = accounts ??
      [
        for (final c in people) ...[
          StoreCustomer(storeId: 'glass', customerId: c.id),
          StoreCustomer(storeId: 'musical', customerId: c.id),
        ],
      ];
  return LedgerReport.build(
    range: range,
    transactions: entries,
    customers: people,
    stores: const [_glass, _musical],
    balances: LedgerBalances(links, entries),
    now: now ?? DateTime(2026, 11, 23, 15),
  );
}

void main() {
  group('ReportPeriod', () {
    final now = DateTime(2026, 3, 10, 18, 30);

    test('presets cover whole calendar days', () {
      expect(
          ReportPeriod.today.rangeAt(now), DayRange.day(DateTime(2026, 3, 10)));
      expect(ReportPeriod.last7Days.rangeAt(now),
          DayRange(DateTime(2026, 3, 4), DateTime(2026, 3, 10)));
      expect(ReportPeriod.thisMonth.rangeAt(now),
          DayRange(DateTime(2026, 3, 1), DateTime(2026, 3, 10)));
      expect(ReportPeriod.thisYear.rangeAt(now),
          DayRange(DateTime(2026, 1, 1), DateTime(2026, 3, 10)));
      expect(ReportPeriod.custom.rangeAt(now), isNull);
    });

    test('last month handles February and year boundaries', () {
      expect(ReportPeriod.lastMonth.rangeAt(now),
          DayRange(DateTime(2026, 2, 1), DateTime(2026, 2, 28)));
      expect(ReportPeriod.lastMonth.rangeAt(DateTime(2026, 1, 5)),
          DayRange(DateTime(2025, 12, 1), DateTime(2025, 12, 31)));
    });

    test('a range includes entries dated at any time on its last day', () {
      final range = DayRange(DateTime(2026, 3, 1), DateTime(2026, 3, 10));
      expect(range.contains(DateTime(2026, 3, 10, 23, 59)), isTrue);
      expect(range.contains(DateTime(2026, 3, 11)), isFalse);
      expect(range.dayCount, 10);
      expect(() => DayRange(DateTime(2026, 3, 2), DateTime(2026, 3, 1)),
          throwsArgumentError);
    });
  });

  group('LedgerReport', () {
    final range = DayRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30));

    test('totals only entries inside the period, exactly to the poisha', () {
      final report = _report(range: range, entries: [
        _entry('1', 'a', TransactionType.sell, 0.1, DateTime(2026, 11, 2)),
        _entry('2', 'a', TransactionType.sell, 0.2, DateTime(2026, 11, 3)),
        _entry('3', 'a', TransactionType.payment, 0.3, DateTime(2026, 11, 4)),
        _entry('4', 'a', TransactionType.sell, 500, DateTime(2026, 10, 31)),
      ]);
      expect(report.sales, 0.3);
      expect(report.collections, 0.3);
      expect(report.dueChange, 0);
      expect(report.saleCount, 2);
      expect(report.paymentCount, 1);
      expect(report.collectionRate, 1);
    });

    test('splits activity by store and payment method', () {
      final report = _report(range: range, entries: [
        _entry('1', 'a', TransactionType.sell, 1000, DateTime(2026, 11, 2)),
        _entry('2', 'b', TransactionType.sell, 400, DateTime(2026, 11, 2),
            storeId: 'musical'),
        _entry('3', 'a', TransactionType.payment, 300, DateTime(2026, 11, 3),
            method: 'bKash'),
        _entry('4', 'b', TransactionType.payment, 100, DateTime(2026, 11, 3),
            storeId: 'musical', method: 'Cash'),
        _entry('5', 'a', TransactionType.payment, 50, DateTime(2026, 11, 4)),
      ]);
      final glass = report.stores.firstWhere((s) => s.storeId == 'glass');
      final musical = report.stores.firstWhere((s) => s.storeId == 'musical');
      expect([glass.sales, glass.collections, glass.due], [1000, 350, 650]);
      expect(
          [musical.sales, musical.collections, musical.due], [400, 100, 300]);
      expect(report.collectionsByMethod, {
        'bKash': 300.0,
        'Cash': 100.0,
        LedgerReport.unspecifiedMethod: 50.0
      });
      expect(report.topBuyers.map((r) => r.customer.id), ['a', 'b']);
      expect(report.topBuyers.first.entries, 1);
    });

    test('uses daily buckets for a month and monthly buckets for a year', () {
      final monthly = _report(range: range, entries: [
        _entry('1', 'a', TransactionType.sell, 10, DateTime(2026, 11, 30)),
      ]);
      expect(monthly.trend, hasLength(30));
      expect(monthly.trend.last.sales, 10);
      expect(monthly.trend.first.monthly, isFalse);

      final year = _report(
        range: DayRange(DateTime(2026, 1, 1), DateTime(2026, 11, 23)),
        entries: [
          _entry('1', 'a', TransactionType.sell, 10, DateTime(2026, 2, 14)),
          _entry('2', 'a', TransactionType.payment, 4, DateTime(2026, 2, 20)),
        ],
      );
      expect(year.trend, hasLength(11));
      expect(year.trend[1].monthly, isTrue);
      expect([year.trend[1].sales, year.trend[1].collections], [10, 4]);
    });

    test('flags customers who owe and have not paid for 30 days', () {
      final now = DateTime(2026, 11, 23);
      final report = _report(
        range: range,
        now: now,
        customers: [
          _customer('late'),
          _customer('recent'),
          _customer('new'),
          _customer('opening'),
          _customer('settled'),
          _customer('archived', active: false),
        ],
        accounts: const [
          StoreCustomer(storeId: 'glass', customerId: 'late'),
          StoreCustomer(storeId: 'glass', customerId: 'recent'),
          StoreCustomer(storeId: 'glass', customerId: 'new'),
          StoreCustomer(
              storeId: 'glass', customerId: 'opening', openingBalance: 900),
          StoreCustomer(storeId: 'glass', customerId: 'settled'),
          StoreCustomer(
              storeId: 'glass', customerId: 'archived', openingBalance: 50),
        ],
        entries: [
          _entry('1', 'late', TransactionType.sell, 500, DateTime(2026, 9, 1)),
          _entry(
              '2', 'late', TransactionType.payment, 100, DateTime(2026, 10, 1)),
          _entry(
              '3', 'recent', TransactionType.sell, 500, DateTime(2026, 9, 1)),
          _entry('4', 'recent', TransactionType.payment, 100,
              DateTime(2026, 11, 20)),
          _entry('5', 'new', TransactionType.sell, 200, DateTime(2026, 11, 20)),
          _entry(
              '6', 'settled', TransactionType.sell, 80, DateTime(2026, 8, 1)),
          _entry('7', 'settled', TransactionType.payment, 80,
              DateTime(2026, 8, 2)),
        ],
      );
      expect(report.followUps.map((r) => r.customer.id), ['opening', 'late']);
      final late = report.followUps.last;
      expect(late.due, 400);
      expect(late.lastPayment, DateTime(2026, 10, 1));
      expect(late.daysSincePayment, 53);
      expect(report.followUps.first.lastPayment, isNull);
    });

    test('an empty period reports no rate instead of dividing by zero', () {
      final report = _report(range: range, entries: const []);
      expect(report.isEmpty, isTrue);
      expect(report.collectionRate, isNull);
      expect(report.trend.every((b) => b.sales == 0), isTrue);
    });

    test('a payment at one store does not hide a stale debt at another', () {
      final now = DateTime(2026, 11, 23);
      final report = _report(
        range: range,
        now: now,
        customers: [_customer('bondon')],
        accounts: const [
          StoreCustomer(storeId: 'glass', customerId: 'bondon'),
          StoreCustomer(storeId: 'musical', customerId: 'bondon'),
        ],
        entries: [
          // Owes Khan Musical and last paid there 90 days ago...
          _entry(
              '1', 'bondon', TransactionType.sell, 9000, DateTime(2026, 7, 1),
              storeId: 'musical'),
          _entry('2', 'bondon', TransactionType.payment, 1000,
              DateTime(2026, 8, 25),
              storeId: 'musical'),
          // ...but paid Khan Glass five days ago.
          _entry(
              '3', 'bondon', TransactionType.sell, 700, DateTime(2026, 11, 1)),
          _entry('4', 'bondon', TransactionType.payment, 500,
              DateTime(2026, 11, 18)),
        ],
      );
      expect(report.followUps, hasLength(1));
      final row = report.followUps.single;
      expect(row.due, 8000, reason: 'only the overdue store counts');
      expect(row.lastPayment, DateTime(2026, 8, 25));
      expect(row.daysSincePayment, 90);
    });

    test('a new sale does not make an unpaid opening balance look recent', () {
      final now = DateTime(2026, 11, 23);
      final accounts = const [
        StoreCustomer(
            storeId: 'glass', customerId: 'opening', openingBalance: 50000),
        StoreCustomer(storeId: 'glass', customerId: 'fresh'),
      ];
      final entries = [
        // Owed 50,000 from the paper books, never paid, and bought more today.
        _entry('1', 'opening', TransactionType.sell, 100, now),
        // A first sale today with no older debt is not overdue yet.
        _entry('2', 'fresh', TransactionType.sell, 100, now),
      ];
      final report = _report(
        range: range,
        now: now,
        customers: [_customer('opening'), _customer('fresh')],
        accounts: accounts,
        entries: entries,
      );
      expect(report.followUps.map((r) => r.customer.id), ['opening']);

      final ages = dueAges(
        transactions: entries,
        customers: [_customer('opening'), _customer('fresh')],
        balances: LedgerBalances(accounts, entries),
        now: now,
      );
      expect(ages['opening']!.days, isNull);
      expect(ages['opening']!.needsFollowUp, isTrue);
      expect(ages['fresh']!.days, 0);
      expect(ages['fresh']!.needsFollowUp, isFalse);
    });

    test('a debt that began after the account was settled is new', () {
      final now = DateTime(2026, 11, 23);
      final customers = [
        _customer('regular'),
        _customer('sameday'),
        _customer('advance'),
        _customer('opening'),
      ];
      const accounts = [
        StoreCustomer(storeId: 'glass', customerId: 'regular'),
        StoreCustomer(storeId: 'glass', customerId: 'sameday'),
        StoreCustomer(storeId: 'glass', customerId: 'advance'),
        StoreCustomer(
            storeId: 'glass', customerId: 'opening', openingBalance: 300),
      ];
      final entries = [
        // Paid in full in September, bought on credit again yesterday.
        _entry(
            '1', 'regular', TransactionType.sell, 1000, DateTime(2026, 9, 1)),
        _entry('2', 'regular', TransactionType.payment, 1000,
            DateTime(2026, 9, 5)),
        _entry(
            '3', 'regular', TransactionType.sell, 800, DateTime(2026, 11, 22)),
        // Settled long ago; bought and part-paid on the same recent day.
        _entry('4', 'sameday', TransactionType.sell, 500, DateTime(2026, 8, 1)),
        _entry(
            '5', 'sameday', TransactionType.payment, 500, DateTime(2026, 8, 2)),
        _entry(
            '6', 'sameday', TransactionType.sell, 900, DateTime(2026, 11, 20)),
        _entry('7', 'sameday', TransactionType.payment, 100,
            DateTime(2026, 11, 20)),
        // An old advance, used up by a sale last week.
        _entry(
            '8', 'advance', TransactionType.payment, 200, DateTime(2026, 7, 1)),
        _entry(
            '9', 'advance', TransactionType.sell, 700, DateTime(2026, 11, 16)),
        // The opening due was cleared, then a new sale two days ago.
        _entry('10', 'opening', TransactionType.payment, 300,
            DateTime(2026, 6, 1)),
        _entry(
            '11', 'opening', TransactionType.sell, 450, DateTime(2026, 11, 21)),
      ];
      final balances = LedgerBalances(accounts, entries);
      final ages = dueAges(
        transactions: entries,
        customers: customers,
        balances: balances,
        now: now,
      );

      expect(ages['regular']!.days, 1);
      expect(ages['regular']!.lastPayment, isNull,
          reason: 'the September payment settled an earlier debt');
      expect(ages['regular']!.needsFollowUp, isFalse);

      expect(ages['sameday']!.days, 3);
      expect(ages['sameday']!.lastPayment, DateTime(2026, 11, 20));

      expect(ages['advance']!.days, 7);
      expect(ages['advance']!.lastPayment, isNull);

      expect(ages['opening']!.days, 2);
      expect(ages['opening']!.needsFollowUp, isFalse);

      final report = _report(
        range: DayRange(DateTime(2026, 11, 1), now),
        now: now,
        customers: customers,
        accounts: accounts,
        entries: entries,
      );
      expect(report.followUps, isEmpty);
    });

    test('a debt never cleared still ages from its last payment', () {
      final now = DateTime(2026, 11, 23);
      final customers = [_customer('late')];
      const accounts = [StoreCustomer(storeId: 'glass', customerId: 'late')];
      final entries = [
        _entry('1', 'late', TransactionType.sell, 500, DateTime(2026, 9, 1)),
        _entry(
            '2', 'late', TransactionType.payment, 100, DateTime(2026, 10, 1)),
        // A later sale adds to the debt but does not make it new.
        _entry('3', 'late', TransactionType.sell, 50, DateTime(2026, 11, 22)),
      ];
      final age = dueAges(
        transactions: entries,
        customers: customers,
        balances: LedgerBalances(accounts, entries),
        now: now,
      )['late']!;
      expect(age.lastPayment, DateTime(2026, 10, 1));
      expect(age.days, 53);
      expect(age.needsFollowUp, isTrue);
    });
  });
}
