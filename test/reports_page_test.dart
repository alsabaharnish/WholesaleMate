import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports_page.dart';
import 'package:wholesalemate/theme.dart';

const _stores = [
  Store(
    id: 'glass',
    storeName: 'Khan Glass and Crockery Wholesale',
    ownerName: 'Owner',
    location: 'Dhaka',
    phone: '01700000000',
    status: StoreStatus.active,
  ),
  Store(
    id: 'musical',
    storeName: 'Khan Musical',
    ownerName: 'Owner',
    location: 'Dhaka',
    phone: '01700000000',
    status: StoreStatus.active,
  ),
];

const _customers = [
  Customer(
    id: 'rahman',
    ownerId: 'owner',
    shopName: 'Rahman Enterprise and General Store',
    ownerName: 'Md Rahman',
    location: 'Old Dhaka',
    phone: '01700000000',
  ),
  Customer(
    id: 'bondon',
    ownerId: 'owner',
    shopName: 'Bondon Store',
    ownerName: 'Md Bondon',
    location: 'Dhaka',
    phone: '01700000001',
  ),
];

const _accounts = [
  StoreCustomer(storeId: 'glass', customerId: 'rahman'),
  StoreCustomer(storeId: 'musical', customerId: 'bondon', openingBalance: 7000),
];

final _now = DateTime(2026, 11, 23, 12);

LedgerTransaction _entry(
  String id,
  String customer,
  TransactionType type,
  double amount,
  DateTime date, {
  String store = 'glass',
}) =>
    LedgerTransaction(
      id: id,
      storeId: store,
      customerId: customer,
      type: type,
      description: 'Entry $id',
      amount: amount,
      date: date,
      paymentMethod: type == TransactionType.payment ? 'bKash' : '',
    );

final _transactions = [
  _entry('1', 'rahman', TransactionType.sell, 1234567.5, DateTime(2026, 11, 3)),
  _entry(
      '2', 'rahman', TransactionType.payment, 200000, DateTime(2026, 11, 20)),
  _entry('3', 'rahman', TransactionType.sell, 9000, DateTime(2026, 10, 5)),
];

Widget _host(Widget child, {double textScale = 1, ThemeMode? mode}) =>
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode ?? ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: child),
    );

Widget _reports({ValueChanged<Customer>? onOpenLedger}) => ReportsView(
      transactions: _transactions,
      customers: _customers,
      stores: _stores,
      balances: LedgerBalances(_accounts, _transactions),
      onOpenLedger: onOpenLedger ?? (_) {},
      now: () => _now,
    );

void main() {
  testWidgets('summarises this month and lists who needs a follow-up',
      (tester) async {
    Customer? opened;
    await tester.pumpWidget(_host(_reports(onOpenLedger: (c) => opened = c)));
    await tester.pumpAndSettle();

    expect(find.text('Sales'), findsWidgets);
    expect(find.text('৳1,234,567.50'), findsWidgets);
    expect(find.text('৳200,000'), findsWidgets);
    expect(find.text('16%'), findsOneWidget);

    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Needs follow-up'), 300,
        scrollable: list);
    await tester.scrollUntilVisible(find.text('No payment recorded'), 200,
        scrollable: list);
    await tester.tap(find.text('No payment recorded'));
    expect(opened?.id, 'bondon');
  });

  testWidgets('changing the period recalculates the totals', (tester) async {
    await tester.pumpWidget(_host(_reports()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last month'));
    await tester.pumpAndSettle();
    expect(find.text('৳9,000'), findsWidgets);
    expect(find.text('—'), findsNothing);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('No entries in this period'), findsOneWidget);
  });

  testWidgets('the trend can be read as a list', (tester) async {
    await tester.pumpWidget(_host(_reports()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show as list'));
    await tester.pumpAndSettle();
    expect(find.text('3 Nov'), findsOneWidget);
    expect(find.text('20 Nov'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('reports fit a 320px phone at 2x text ($mode)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_host(_reports(), textScale: 2, mode: mode));
      await tester.pumpAndSettle();
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('entries can be filtered by business date', (tester) async {
    await tester.pumpWidget(_host(TransactionsPage(
      customers: _customers,
      transactions: _transactions,
      onAdd: (_) {},
      onEdit: (_) {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('Entry 3'), findsOneWidget);

    await tester.tap(find.text('Any date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last month').last);
    await tester.pumpAndSettle();

    // Relative to the real clock, last month cannot contain both November
    // and October 2026 entries, so the list must have narrowed.
    final visible = ['Entry 1', 'Entry 2', 'Entry 3']
        .where((t) => find.text(t).evaluate().isNotEmpty)
        .length;
    expect(visible, lessThan(3));
    expect(find.text('Last month'), findsOneWidget);
  });
}
