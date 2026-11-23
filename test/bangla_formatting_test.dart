import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wholesalemate/accounting_calculator.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';
import 'package:wholesalemate/reports_page.dart';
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
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01700000001',
);

final _entries = [
  LedgerTransaction(
    id: '1',
    storeId: 'glass',
    customerId: 'bondon',
    type: TransactionType.sell,
    description: 'Glass',
    amount: 12000,
    date: DateTime(2026, 11, 3),
    paymentMethod: '',
  ),
  LedgerTransaction(
    id: '2',
    storeId: 'glass',
    customerId: 'bondon',
    type: TransactionType.payment,
    description: 'Cash',
    amount: 2000,
    date: DateTime(2026, 11, 20),
    paymentMethod: '',
  ),
];

Widget _banglaApp(Widget home) => MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('bn'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    );

void main() {
  group('in Bangla', () {
    setUp(() async {
      await initializeDateFormatting('bn');
      L10n.use(const Locale('bn'));
    });

    tearDown(() => L10n.use(const Locale('en')));

    test('money uses Bengali digits and lakh grouping', () {
      expect(formatMoney(1234567.5), '৳১২,৩৪,৫৬৭.৫০');
      expect(formatMoney(6000), '৳৬,০০০');
      expect(formatMoney(0), '৳০');
      expect(formatCompactMoney(99999), '৳৯৯,৯৯৯');
      expect(formatCompactMoney(1234567), '৳১২.৩ লাখ');
      expect(formatCompactMoney(123456789), '৳১২.৩ কোটি');
    });

    test('editable amounts stay ASCII', () {
      expect(formatAmountForInput(1250.5), '1250.5');
    });

    test('dates use Bangla months, weekdays and digits', () {
      expect(formatDate(DateTime(2026, 11, 3)), '০৩ নভে ২০২৬');
      final now = DateTime(2026, 8, 2);
      expect(formatDayLabel(now, now: now), 'আজ');
      expect(formatDayLabel(DateTime(2026, 7, 31), now: now), 'শুক্রবার');
      expect(formatDateWith('d MMM', DateTime(2026, 11, 3)), '৩ নভে');
    });

    test('report periods are translated', () {
      expect(ReportPeriod.thisMonth.label, 'এই মাস');
      expect(ReportPeriod.last7Days.label, 'গত ৭ দিন');
      expect(ReportPeriod.today.label, 'আজ');
    });

    test('balances and the due reminder follow the language', () {
      expect(CustomerStatement.describeBalance(500), '৳৫০০ বাকি');
      expect(CustomerStatement.describeBalance(-200), '৳২০০ অগ্রিম');
      final reminder = composeDueReminder(
        ownerName: 'Ali',
        due: 1500,
        businessName: 'Sobuj Store',
      );
      expect(reminder, contains('৳১,৫০০'));
      expect(reminder, endsWith('ধন্যবাদ,\n\nSobuj Store'));
    });

    test('CSV stays English and ASCII', () {
      final customer = Customer(
        id: 'c1',
        shopName: 'Bondhon',
        ownerName: 'Rahim',
        phone: '01700000000',
        location: '',
        active: true,
      );
      final csv = customersCsv(
        [customer],
        balances: LedgerBalances(const [], const []),
        storeNamesByCustomer: const {},
      );
      expect(csv, contains('Shop,Owner,Phone'));
      expect(csv, contains('Active,0.00,0.00'));
    });
  });

  group('screens in Bangla', () {
    setUp(() => L10n.use(const Locale('bn')));
    tearDown(() => L10n.use(const Locale('en')));

    testWidgets('reports', (tester) async {
      await tester.pumpWidget(_banglaApp(Scaffold(
        body: ReportsView(
          transactions: _entries,
          customers: const [_customer],
          stores: const [_store],
          balances: LedgerBalances(
            const [StoreCustomer(storeId: 'glass', customerId: 'bondon')],
            _entries,
          ),
          onOpenLedger: (_) {},
          now: () => DateTime(2026, 11, 23, 12),
        ),
      )));
      await tester.pumpAndSettle();
      expect(find.text('এই মাস'), findsOneWidget);
      expect(find.text('৳১২,০০০'), findsWidgets);
      expect(find.text('১৭%'), findsOneWidget);
      expect(find.text('উল্লেখ নেই'), findsOneWidget);
      expect(find.text('১ নভে'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('statement', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_banglaApp(StatementScreen(
        customer: _customer,
        store: _store,
        businessName: 'Khan Trade',
        openingBalance: 500,
        transactions: _entries,
        now: () => DateTime(2026, 12, 2),
      )));
      await tester.pumpAndSettle();
      expect(find.text('হিসাব বিবরণী'), findsWidgets);
      expect(find.text('আগের বাকি'), findsOneWidget);
      expect(find.text('পৃষ্ঠা ১ / ১'), findsOneWidget);
      expect(find.text('৳১০,৫০০ বাকি'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('calculator', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_banglaApp(
        const Scaffold(body: AccountingCalculatorPage()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('হিসাবের ক্যালকুলেটর'), findsOneWidget);
      expect(find.text('সাম্প্রতিক হিসাব'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  test('English output is unchanged after switching back', () async {
    await initializeDateFormatting('bn');
    L10n.use(const Locale('bn'));
    L10n.use(const Locale('en'));
    expect(formatMoney(1234567.5), '৳1,234,567.50');
    expect(formatCompactMoney(1200000), '৳1.2M');
    expect(formatDate(DateTime(2026, 11, 3)), '03 Nov 2026');
    expect(ReportPeriod.thisMonth.label, 'This month');
  });
}
