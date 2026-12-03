import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/accounting_calculator.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/register_screen.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';
import 'package:wholesalemate/widgets.dart';

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01700000000',
);

final _today = DateUtils.dateOnly(DateTime.now());

LedgerTransaction _entry(
  String id,
  TransactionType type,
  double amount,
  int daysAgo, {
  String description = 'Goods',
  String method = '',
}) =>
    LedgerTransaction(
      id: id,
      ownerId: 'owner',
      storeId: 'glass',
      customerId: 'bondon',
      type: type,
      description: description,
      amount: amount,
      date: _today
          .subtract(Duration(days: daysAgo))
          .add(const Duration(hours: 10)),
      paymentMethod: method,
    );

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

Future<List<AppSection>> _pumpDashboard(
  WidgetTester tester,
  List<LedgerTransaction> transactions, {
  ValueChanged<TransactionType>? onAddTransaction,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 2400);
  addTearDown(tester.view.reset);
  final opened = <AppSection>[];
  const account = StoreCustomer(storeId: 'glass', customerId: 'bondon');
  await tester.pumpWidget(_host(
    DashboardPage(
      ownerName: 'Karim Khan',
      businessName: 'Khan Trade',
      customers: const [_bondon],
      transactions: transactions,
      balances: LedgerBalances(const [account], transactions),
      storePerformance: const [],
      storeNames: const {'glass': 'Khan Glass'},
      scopeLabel: 'Khan Glass',
      onAddCustomer: () {},
      onAddTransaction: onAddTransaction,
      onOpenLedger: (_) {},
      onOpenSection: opened.add,
      onOpenCalculator: () {},
    ),
  ));
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  group('bug fixes', bugFixes);
  group('due totals', dashboardAgreesWithDues);

  testWidgets('the week card adds up only the last seven days', (tester) async {
    await _pumpDashboard(tester, [
      _entry('a', TransactionType.sell, 100, 0),
      _entry('b', TransactionType.sell, 50, 6),
      // A day too old for the week.
      _entry('c', TransactionType.sell, 1000, 7),
      _entry('d', TransactionType.payment, 30, 3, method: 'Cash'),
    ]);

    final week = find.ancestor(
      of: find.text('Last 7 days'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: week, matching: find.text(formatMoney(150))),
      findsOneWidget,
    );
    expect(
      find.descendant(of: week, matching: find.text(formatMoney(30))),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the hero opens the dues list and names the scope',
      (tester) async {
    final opened = await _pumpDashboard(tester, [
      _entry('a', TransactionType.sell, 500, 0),
    ]);

    expect(find.text('Outstanding due · Khan Trade'), findsOneWidget);
    await tester.tap(find.textContaining('needs collection'));
    expect(opened, [AppSection.dues]);
  });

  testWidgets('quick entry tiles are disabled when the store cannot record',
      (tester) async {
    await _pumpDashboard(tester, const [], onAddTransaction: null);
    final tile = tester.widget<QuickActionTile>(
      find.widgetWithText(QuickActionTile, 'Record sale'),
    );
    expect(tile.onTap, isNull);

    TransactionType? recorded;
    await _pumpDashboard(
      tester,
      const [],
      onAddTransaction: (type) => recorded = type,
    );
    await tester.tap(find.text('Record payment'));
    expect(recorded, TransactionType.payment);
  });

  testWidgets('an entry without a description shows no stray separator',
      (tester) async {
    await _pumpDashboard(tester, [
      _entry('a', TransactionType.payment, 75, 0,
          description: '', method: 'Cash'),
    ]);
    expect(find.textContaining(' • Cash'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^ • ')), findsNothing);
  });

  testWidgets('a section header keeps its action at the right edge',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(
      SectionHeader(
        title: 'Recent entries',
        trailing: TextButton(onPressed: () {}, child: const Text('View all')),
      ),
    ));
    final header = tester.getRect(find.byType(SectionHeader));
    final action = tester.getRect(find.byType(TextButton));
    expect(header.right - action.right, lessThan(1));
  });
}

class _UnusedAuth extends Fake implements FirebaseAuth {}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

void bugFixes() {
  test('a calculator result copies rounded to the poisha', () {
    final calculator = AccountingCalculator();
    for (final digit in '1234'.split('')) {
      calculator.inputDigit(digit);
    }
    calculator.inputDecimal();
    calculator.inputDigit('5');
    calculator.chooseOperation(CalculatorOperation.multiply);
    calculator.inputDigit('1');
    calculator.inputDecimal();
    for (final digit in '075'.split('')) {
      calculator.inputDigit(digit);
    }
    calculator.calculate();
    expect(calculator.copyText, '1327.09');
  });

  testWidgets('a too-long business name is called a name, not a number',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BusinessDetailsScreen(
        email: 'owner@example.com',
        authService: AuthService(auth: _UnusedAuth()),
        registrationService: RegistrationService(
          auth: _UnusedAuth(),
          firestore: _UnusedFirestore(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business name'),
      'A' * 161,
    );
    await tester.tap(find.text('Create my workspace'));
    await tester.pumpAndSettle();
    expect(find.text('This number is too long.'), findsNothing);
    expect(find.textContaining('Business name must be under'), findsOneWidget);
  });
}

void dashboardAgreesWithDues() {
  test(
      "an unticked store account's debt counts in the dashboard's due, as it "
      'does in the dues list', () {
    const stores = [
      Store(
        id: 'a',
        storeName: 'Khan Glass',
        ownerName: 'Karim',
        location: '',
        phone: '',
        status: StoreStatus.active,
      ),
      Store(
        id: 'b',
        storeName: 'Khan Musical',
        ownerName: 'Karim',
        location: '',
        phone: '',
        status: StoreStatus.active,
      ),
    ];
    const gone = Customer(
      id: 'gone',
      shopName: 'Closed Shop',
      ownerName: 'X',
      location: '',
      phone: '',
      active: false,
    );
    final view = LedgerView(
      stores: stores,
      customers: const [_bondon, gone],
      accounts: const [
        StoreCustomer(storeId: 'a', customerId: 'bondon', openingBalance: 500),
        // Unticked in the customer form while 300 was still owed.
        StoreCustomer(
          storeId: 'b',
          customerId: 'bondon',
          openingBalance: 300,
          active: false,
        ),
        // A deactivated customer stays out of the dashboard.
        StoreCustomer(storeId: 'a', customerId: 'gone', openingBalance: 900),
      ],
      transactions: const [],
    );

    final dashboard = view.activeOnly.balances.totalDue;
    // The dues list: every account of each active customer.
    final dues = view.customers
        .where((customer) => customer.isActive)
        .fold<double>(0, (total, c) => total + view.balances.dueOf(c.id));
    expect(dashboard, 800);
    expect(dues, dashboard);
  });
}
