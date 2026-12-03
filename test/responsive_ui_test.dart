import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';

const _activeCustomer = Customer(
  id: 'active',
  ownerId: 'owner',
  shopName: 'Rahman Enterprise and General Store',
  ownerName: 'Md Rahman',
  location: 'Old Dhaka',
  phone: '01700000000',
);

const _inactiveCustomer = Customer(
  id: 'inactive',
  ownerId: 'owner',
  shopName: 'A Very Long Archived Wholesale Customer Name',
  ownerName: 'Archived Owner With Long Name',
  location: 'Chattogram',
  phone: '01800000000',
  active: false,
);

const _accounts = <StoreCustomer>[
  StoreCustomer(storeId: 'store-1', customerId: 'active', ownerId: 'owner'),
  StoreCustomer(storeId: 'store-1', customerId: 'inactive', ownerId: 'owner'),
];

final _transactions = <LedgerTransaction>[
  LedgerTransaction(
    id: 'sale-active',
    ownerId: 'owner',
    storeId: 'store-1',
    customerId: 'active',
    type: TransactionType.sell,
    description: 'Premium household products',
    amount: 987654.75,
    date: DateTime(2026, 8, 8),
  ),
  LedgerTransaction(
    id: 'sale-inactive',
    ownerId: 'owner',
    storeId: 'store-1',
    customerId: 'inactive',
    type: TransactionType.sell,
    description: 'Archived balance',
    amount: 456789.25,
    date: DateTime(2026, 8, 7),
  ),
];

Widget _host(
  Widget child, {
  ThemeMode mode = ThemeMode.light,
  double textScale = 1,
}) =>
    MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(body: child),
    );

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('premium dashboard remains usable at 320px', (tester) async {
    _setViewport(tester, const Size(320, 760));
    final balances = LedgerBalances([_accounts[0]], [_transactions[0]]);

    await tester.pumpWidget(
      _host(
        DashboardPage(
          ownerName: 'Arnish',
          businessName: 'WholesaleMate Trading',
          customers: const [_activeCustomer],
          transactions: [_transactions[0]],
          balances: balances,
          storePerformance: const [],
          storeNames: const {'store-1': 'Khan Glass'},
          scopeLabel: 'Khan Glass',
          onAddCustomer: () {},
          onAddTransaction: (_) {},
          onOpenLedger: (_) {},
          onOpenSection: (_) {},
          onOpenCalculator: () {},
        ),
        textScale: 2,
      ),
    );

    await tester.pumpAndSettle();
    expect(find.textContaining('Good '), findsOneWidget);
    expect(
      find.text('Outstanding due · WholesaleMate Trading'),
      findsOneWidget,
    );
    expect(find.text('Record sale'), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inactive customer card does not overflow at 360px',
      (tester) async {
    _setViewport(tester, const Size(360, 760));
    final search = TextEditingController();
    addTearDown(search.dispose);
    final balances = LedgerBalances(_accounts, _transactions);

    await tester.pumpWidget(
      _host(
        CustomersPage(
          customers: const [_activeCustomer, _inactiveCustomer],
          balances: balances,
          searchController: search,
          onOpenLedger: (_) {},
          onEdit: (_) {},
          onSetActive: (_, __) {},
          onAdd: () {},
        ),
        textScale: 1.3,
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Inactive'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dues can include archived balances without narrow overflow',
      (tester) async {
    _setViewport(tester, const Size(360, 800));
    final balances = LedgerBalances(_accounts, _transactions);

    await tester.pumpWidget(
      _host(
        DuesPage(
          customers: const [_activeCustomer, _inactiveCustomer],
          balances: balances,
          onOpenLedger: (_) {},
          onReminder: (_, __) {},
          onCall: (_) {},
          onCollect: (_) {},
        ),
        mode: ThemeMode.dark,
        textScale: 1.3,
      ),
    );

    await tester.tap(find.text('Include inactive (1)'));
    await tester.pumpAndSettle();
    // The ageing card sits above the list, so the archived card is found by
    // scrolling the page rather than in the first screenful.
    await tester.scrollUntilVisible(
      find.text('Inactive'),
      300,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('Inactive'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transaction form remains usable at 320px and 2x text',
      (tester) async {
    _setViewport(tester, const Size(320, 700));

    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => showDialog<LedgerTransaction>(
                context: context,
                builder: (_) => const TransactionFormDialog(
                  customers: [_activeCustomer],
                  initialType: TransactionType.sell,
                  storeId: 'store-1',
                  storeName: 'Khan Glass',
                  initialCustomer: _activeCustomer,
                ),
              ),
              child: const Text('Open form'),
            ),
          ),
        ),
        textScale: 2,
      ),
    );

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    expect(find.text('Record a sale'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('customer ledger remains usable at 320px and 2x text',
      (tester) async {
    _setViewport(tester, const Size(320, 760));

    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => showDialog<LedgerAction>(
                context: context,
                builder: (_) => LedgerDialog(
                  customer: _activeCustomer,
                  storeName: 'Khan Glass',
                  openingBalance: 0,
                  transactions: [_transactions.first],
                  balance: _transactions.first.amount,
                  onCall: () {},
                  onWhatsApp: () {},
                ),
              ),
              child: const Text('Open ledger'),
            ),
          ),
        ),
        mode: ThemeMode.dark,
        textScale: 2,
      ),
    );

    await tester.tap(find.text('Open ledger'));
    await tester.pumpAndSettle();
    expect(find.text(_activeCustomer.shopName), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only ledger hides write actions but keeps history visible',
      (tester) async {
    _setViewport(tester, const Size(360, 760));

    await tester.pumpWidget(
      _host(
        LedgerDialog(
          customer: _activeCustomer,
          storeName: 'Khan Glass',
          openingBalance: 0,
          transactions: [_transactions.first],
          balance: _transactions.first.amount,
          canRecord: false,
          canEditEntries: false,
          readOnlyReason: 'Khan Glass is suspended.',
          onCall: () {},
          onWhatsApp: () {},
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Khan Glass is suspended.'), findsOneWidget);
    expect(find.text('Add sale'), findsNothing);
    expect(find.text('Add payment'), findsNothing);
    expect(find.byTooltip('Edit entry'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Premium household products'),
      500,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Premium household products'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty suspended transaction view offers no failing write action',
      (tester) async {
    await tester.pumpWidget(
      _host(
        TransactionsPage(
          customers: const [_activeCustomer],
          transactions: const [],
          readOnlyReason: 'Khan Glass is suspended.',
          onAdd: (_) => fail('read-only view must not offer a write'),
          onEdit: (_) => fail('read-only view must not offer an edit'),
        ),
      ),
    );

    expect(find.text('Khan Glass is suspended.'), findsOneWidget);
    expect(find.text('Record the first sale'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
