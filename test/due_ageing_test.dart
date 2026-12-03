import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';
import 'package:wholesalemate/theme.dart';

Customer _customer(String id, String name) => Customer(
      id: id,
      shopName: name,
      ownerName: 'Owner $id',
      location: '',
      phone: '0170000000$id',
    );

final _asOf = DateTime(2026, 12, 3);

DueAge _age(int? days) => DueAge(lastPayment: null, days: days, asOf: _asOf);

final _customers = [
  _customer('1', 'Fresh Traders'),
  _customer('2', 'Month Store'),
  _customer('3', 'Quarter Mart'),
  _customer('4', 'Old Hardware'),
  _customer('5', 'Paper Books Shop'),
  _customer('6', 'Settled Shop'),
];

final _balances = LedgerBalances(
  [
    const StoreCustomer(storeId: 's', customerId: '1', openingBalance: 100),
    const StoreCustomer(storeId: 's', customerId: '2', openingBalance: 200),
    const StoreCustomer(storeId: 's', customerId: '3', openingBalance: 300),
    const StoreCustomer(storeId: 's', customerId: '4', openingBalance: 400.5),
    const StoreCustomer(storeId: 's', customerId: '5', openingBalance: 500),
    const StoreCustomer(storeId: 's', customerId: '6'),
  ],
  const <LedgerTransaction>[],
);

final _ages = {
  '1': _age(30),
  '2': _age(31),
  '3': _age(90),
  '4': _age(91),
  '5': _age(null),
};

void main() {
  test('bands follow the usual 30/60/90 day cut-offs', () {
    expect(DueAgeBand.of(_age(0)), DueAgeBand.upTo30);
    expect(DueAgeBand.of(_age(30)), DueAgeBand.upTo30);
    expect(DueAgeBand.of(_age(31)), DueAgeBand.upTo60);
    expect(DueAgeBand.of(_age(60)), DueAgeBand.upTo60);
    expect(DueAgeBand.of(_age(61)), DueAgeBand.upTo90);
    expect(DueAgeBand.of(_age(90)), DueAgeBand.upTo90);
    expect(DueAgeBand.of(_age(91)), DueAgeBand.over90);
    expect(DueAgeBand.of(_age(null)), DueAgeBand.undated);
    expect(DueAgeBand.of(null), DueAgeBand.undated);
  });

  test('every band is listed and the bands add up to the total due', () {
    final buckets = dueAgeBuckets(
      customers: _customers,
      balances: _balances,
      ages: _ages,
    );
    expect(buckets.map((b) => b.band), DueAgeBand.values);
    expect(buckets.map((b) => b.amount), [100, 200, 300, 400.5, 500]);
    expect(buckets.map((b) => b.customers), [1, 1, 1, 1, 1]);
    // The settled shop owes nothing and is in no band.
    expect(
      buckets.fold<double>(0, (total, b) => total + b.amount),
      _balances.totalDue,
    );
  });

  testWidgets('tapping a band lists only its customers, and again clears it',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: DuesPage(
          customers: _customers,
          balances: _balances,
          ages: _ages,
          onOpenLedger: (_) {},
          onReminder: (_, __) {},
          onCall: (_) {},
          onCollect: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Due ageing'), findsOneWidget);
    expect(find.text('From paper books'), findsOneWidget);
    expect(find.text('Old Hardware'), findsOneWidget);
    expect(find.text('Fresh Traders'), findsOneWidget);

    await tester.tap(find.text('Over 90 days'));
    await tester.pumpAndSettle();
    expect(find.text('Old Hardware'), findsOneWidget);
    expect(find.text('Fresh Traders'), findsNothing);
    expect(find.text('Quarter Mart'), findsNothing);
    // The band's amount is shown on its tile and as the customer's due.
    expect(find.text(formatMoney(400.5)), findsWidgets);

    await tester.tap(find.text('Over 90 days'));
    await tester.pumpAndSettle();
    expect(find.text('Fresh Traders'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
