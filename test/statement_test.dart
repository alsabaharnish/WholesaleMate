import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';
import 'package:wholesalemate/statement.dart';
import 'package:wholesalemate/statement_screen.dart';
import 'package:wholesalemate/theme.dart';

const _store = Store(
  id: 'glass',
  storeName: 'Khan Glass',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);

const _customer = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'বন্ধন স্টোর',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01712345678',
);

LedgerTransaction _entry(
  String id,
  TransactionType type,
  double amount,
  DateTime date, {
  String customer = 'bondon',
  String store = 'glass',
  String description = 'Stock',
}) =>
    LedgerTransaction(
      id: id,
      storeId: store,
      customerId: customer,
      type: type,
      description: description,
      amount: amount,
      date: date,
      createdAt: date,
    );

final _entries = [
  _entry('1', TransactionType.sell, 1000, DateTime(2026, 9, 10)),
  _entry('2', TransactionType.payment, 300, DateTime(2026, 10, 5)),
  _entry('3', TransactionType.sell, 0.1, DateTime(2026, 11, 2)),
  _entry('4', TransactionType.sell, 0.2, DateTime(2026, 11, 3)),
  _entry('5', TransactionType.payment, 2000, DateTime(2026, 11, 20)),
  _entry('6', TransactionType.sell, 50, DateTime(2026, 12, 1)),
  // Another store's and another customer's entries never appear.
  _entry('x', TransactionType.sell, 999, DateTime(2026, 11, 2), store: 'm'),
  _entry('y', TransactionType.sell, 999, DateTime(2026, 11, 2), customer: 'z'),
];

CustomerStatement _statement({DayRange? range}) => CustomerStatement.build(
      customer: _customer,
      store: _store,
      businessName: 'Khan Trade',
      openingBalance: 500,
      transactions: _entries,
      generatedAt: DateTime(2026, 12, 2),
      range: range,
    );

void main() {
  group('CustomerStatement', () {
    test('runs the balance from the opening balance through every entry', () {
      final statement = _statement();
      expect(statement.broughtForward, 500);
      expect(statement.lines.map((l) => l.entry.id),
          ['1', '2', '3', '4', '5', '6']);
      expect(statement.lines.map((l) => l.balance),
          [1500, 1200, 1200.1, 1200.3, -799.7, -749.7]);
      expect(statement.sales, 1050.3);
      expect(statement.payments, 2300);
      expect(statement.closing, -749.7);
    });

    test('a period brings earlier entries forward and stops at its end', () {
      final statement = _statement(
        range: DayRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30)),
      );
      expect(statement.broughtForward, 1200);
      expect(statement.lines.map((l) => l.entry.id), ['3', '4', '5']);
      expect(statement.sales, 0.3);
      expect(statement.payments, 2000);
      expect(statement.closing, -799.7);
      expect(statement.periodLabel, contains('–'));
    });

    test('text statement leads with totals and caps long histories', () {
      final text = _statement().toText(maxEntries: 2);
      expect(text, contains('*Account statement — বন্ধন স্টোর*'));
      expect(text, contains('Khan Trade · Khan Glass'));
      expect(text, contains('Brought forward: ৳500 due'));
      expect(text, contains('*Balance: ৳749.70 advance*'));
      expect(text, contains('Latest 2 of 6 entries:'));
      expect('→'.allMatches(text), hasLength(2));
    });
  });

  group('CSV export', () {
    test('neutralises spreadsheet formulas and quotes separators', () {
      expect(csvField('=HYPERLINK("x")'), '"\'=HYPERLINK(""x"")"');
      expect(csvField('+8801700'), "'+8801700");
      expect(csvField('Rahman, Sons'), '"Rahman, Sons"');
      expect(csvField('Plain'), 'Plain');
      expect(csvField(-5), '-5');
    });

    test('entries keep Bangla text and split sales from payments', () {
      final csv = entriesCsv(
        _entries.take(2),
        customers: {_customer.id: _customer},
        storeNames: {'glass': 'Khan Glass'},
      );
      expect(csv, startsWith('﻿Date,Store,Customer'));
      final rows = csv.trim().split('\r\n');
      expect(rows, hasLength(3));
      expect(rows[1],
          '2026-10-05,Khan Glass,বন্ধন স্টোর,Md Bondon,Payment,Stock,,,300.00');
      expect(rows[2], endsWith('Sale,Stock,,1000.00,'));
    });

    test('customers list what each one owes', () {
      final csv = customersCsv(
        [_customer],
        balances: LedgerBalances(
          const [
            StoreCustomer(
                storeId: 'glass', customerId: 'bondon', openingBalance: 500),
          ],
          const [],
        ),
        storeNamesByCustomer: const {
          'bondon': ['Khan Glass', 'Khan Musical'],
        },
      );
      expect(csv.trim().split('\r\n').last,
          'বন্ধন স্টোর,Md Bondon,01712345678,,Dhaka,Khan Glass; Khan Musical,Active,500.00,0.00');
    });

    test('file names sort by date', () {
      expect(exportFileName('entries', DateTime(2026, 3, 9), 'csv'),
          'wholesalemate-entries-2026-03-09.csv');
    });
  });

  test('rendered pages become a multi-page PDF', () async {
    // A 4×4 white PNG, the format pages are captured in.
    final white = base64.decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAAD0lEQVR4nGP4jwYYSBcAAHg8P8FY7imoAAAAAElFTkSuQmCC',
    );
    final bytes = await buildStatementPdf((
      pages: [white, white],
      title: 'Statement',
      author: 'Khan Trade',
    ));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)),
        hasLength(2));
  });

  test('statement lines are split across A4 pages', () {
    List<StatementLine> lines(int count) => [
          for (var i = 0; i < count; i++)
            StatementLine(
              entry: _entry('$i', TransactionType.sell, 1, DateTime(2026)),
              balance: 0,
            ),
        ];
    expect(paginateStatement(lines(0)), hasLength(1));
    expect(paginateStatement(lines(20)), hasLength(1));
    expect(paginateStatement(lines(21)).map((p) => p.length), [20, 1]);
    expect(paginateStatement(lines(52)).map((p) => p.length), [20, 31, 1]);
  });

  testWidgets('statement screen previews and shares the chosen period',
      (tester) async {
    final shared = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        shared.add(call.arguments as Map<Object?, Object?>);
        return 'dev.fluttercommunity.plus/share/unavailable';
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/share'), null));

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: StatementScreen(
        customer: _customer,
        store: _store,
        businessName: 'Khan Trade',
        openingBalance: 500,
        transactions: _entries,
        now: () => DateTime(2026, 12, 2),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('ACCOUNT STATEMENT'), findsOneWidget);
    expect(find.text('Opening balance'), findsOneWidget);

    await tester.ensureVisible(find.text('Last month'));
    await tester.tap(find.text('Last month'));
    await tester.pumpAndSettle();
    expect(find.text('Balance brought forward'), findsOneWidget);

    await tester.tap(find.text('Share text'));
    await tester.pumpAndSettle();
    expect(shared, hasLength(1));
    expect(shared.single['text'], contains('Brought forward: ৳1,200 due'));
    expect(tester.takeException(), isNull);
  });
}
