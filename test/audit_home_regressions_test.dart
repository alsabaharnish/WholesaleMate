import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _UnusedAuth extends Fake implements FirebaseAuth {}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

/// Serves a fixed two-store ledger without touching Firebase.
class _LedgerService extends FirestoreService {
  _LedgerService() : super(ownerId: 'owner', firestore: _UnusedFirestore());

  final List<Customer> customers = const [_bondon, _rahman];
  final List<Store> stores = const [_glass, _musical];
  final List<StoreCustomer> accounts = _accounts;
  final List<LedgerTransaction> transactions = _entries;

  @override
  Stream<BusinessAccount?> watchBusiness() => Stream.value(null);
  @override
  Stream<List<Customer>> watchCustomers() => Stream.value(customers);
  @override
  Stream<List<LedgerTransaction>> watchTransactions() =>
      Stream.value(transactions);
  @override
  Stream<List<Store>> watchStores() => Stream.value(stores);
  @override
  Stream<List<StoreRequest>> watchStoreRequests() => Stream.value(const []);
  @override
  Stream<List<StoreCustomer>> watchStoreCustomers() => Stream.value(accounts);
}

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
const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01700000000',
);
const _rahman = Customer(
  id: 'rahman',
  ownerId: 'owner',
  shopName: 'Rahman Traders',
  ownerName: 'Md Rahman',
  location: 'Khulna',
  phone: '01800000000',
);

/// Bondon owes Khan Glass and Khan Musical separately; Rahman owes Glass.
const _accounts = <StoreCustomer>[
  StoreCustomer(
    storeId: 'glass',
    customerId: 'bondon',
    ownerId: 'owner',
    openingBalance: 5000,
  ),
  StoreCustomer(
    storeId: 'musical',
    customerId: 'bondon',
    ownerId: 'owner',
    openingBalance: 3000,
  ),
  StoreCustomer(
    storeId: 'glass',
    customerId: 'rahman',
    ownerId: 'owner',
    openingBalance: 1000,
  ),
];

final _entries = <LedgerTransaction>[
  LedgerTransaction(
    id: 'p1',
    ownerId: 'owner',
    storeId: 'glass',
    customerId: 'rahman',
    type: TransactionType.payment,
    description: '৫০ পিস গ্লাস',
    amount: 250,
    date: DateTime(2026, 11, 20),
  ),
];

const _profile = AppUserProfile(
  uid: 'owner',
  email: 'owner@example.com',
  displayName: 'Owner',
  role: AccountRole.wholesaler,
  active: true,
  businessId: 'owner',
);

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _pumpHome(
  WidgetTester tester, {
  _LedgerService? service,
  double textScale = 1,
  Locale? locale,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: HomeScreen(
      profile: _profile,
      authService: AuthService(auth: _UnusedAuth()),
      firestoreService: service ?? _LedgerService(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a landscape phone gets a navigation rail that does not overflow',
      (tester) async {
    // A 360dp-tall phone turned sideways is wider than the compact
    // breakpoint, so it gets the rail rather than the bottom bar.
    _setViewport(tester, const Size(780, 360));
    await _pumpHome(tester);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Sign out'), findsOneWidget);
  });

  testWidgets('tablet rail and wide sidebar lay out without overflow',
      (tester) async {
    for (final size in const [Size(800, 1280), Size(1280, 800)]) {
      _setViewport(tester, size);
      await _pumpHome(tester);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('list pages stay usable with the keyboard up on a small phone',
      (tester) async {
    _setViewport(tester, const Size(320, 640));
    await _pumpHome(tester, textScale: 1.3);
    // The keyboard takes roughly half of a small phone's screen.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);

    for (final label in ['Customers', 'Entries', 'Dues']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('Android back returns to the dashboard before leaving the app',
      (tester) async {
    _setViewport(tester, const Size(400, 900));
    await _pumpHome(tester);

    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    expect(find.text('Bondon Store'), findsWidgets);

    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, isTrue, reason: 'back was handled, not passed to the OS');
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, AppSection.dashboard.index);
  });

  testWidgets('a phone-width customer card shows an advance held elsewhere',
      (tester) async {
    _setViewport(tester, const Size(360, 800));
    final search = TextEditingController();
    addTearDown(search.dispose);
    // Owes Khan Glass 5000 and holds a 2000 advance at Khan Musical.
    final balances = LedgerBalances(
      const [
        StoreCustomer(
          storeId: 'glass',
          customerId: 'bondon',
          openingBalance: 5000,
        ),
        StoreCustomer(
          storeId: 'musical',
          customerId: 'bondon',
          openingBalance: -2000,
        ),
      ],
      const [],
    );

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: CustomersPage(
          customers: const [_bondon],
          balances: balances,
          searchController: search,
          onOpenLedger: (_) {},
          onEdit: (_) {},
          onSetActive: (_, __) {},
          onAdd: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('৳5,000'), findsOneWidget);
    expect(find.text('+ ৳2,000 advance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('due summary counts store accounts, as its label says',
      (tester) async {
    _setViewport(tester, const Size(400, 900));
    await _pumpHome(tester);
    await tester.tap(find.text('Dues').last);
    await tester.pumpAndSettle();

    // Bondon owes two stores and Rahman one: three accounts, two customers.
    expect(find.text('3 accounts have an open balance'), findsOneWidget);
  });

  testWidgets('the inactive filter does not outlive the last inactive customer',
      (tester) async {
    _setViewport(tester, const Size(400, 900));
    final search = TextEditingController();
    addTearDown(search.dispose);
    final balances = LedgerBalances(const [], const []);
    Widget page(List<Customer> customers) => MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: CustomersPage(
              customers: customers,
              balances: balances,
              searchController: search,
              onOpenLedger: (_) {},
              onEdit: (_) {},
              onSetActive: (_, __) {},
              onAdd: () {},
            ),
          ),
        );

    const archived = Customer(
      id: 'archived',
      ownerId: 'owner',
      shopName: 'Archived Shop',
      ownerName: 'Someone',
      location: '',
      phone: '',
      active: false,
    );
    await tester.pumpWidget(page(const [_bondon, archived]));
    await tester.tap(find.text('Inactive (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Bondon Store'), findsNothing);

    // The archived shop is reactivated, so its chip disappears.
    await tester.pumpWidget(page([_bondon, archived.copyWith(active: true)]));
    await tester.pumpAndSettle();
    expect(find.text('Bondon Store'), findsOneWidget);
    expect(find.text('Archived Shop'), findsOneWidget);
  });

  testWidgets('entries can be found by amount and by Bangla digits',
      (tester) async {
    _setViewport(tester, const Size(400, 900));
    await _pumpHome(tester);
    await tester.tap(find.text('Entries').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '250');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No matching entries'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '50');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No matching entries'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '999');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No matching entries'), findsOneWidget);
  });

  group('in Bangla on a small phone with large text', () {
    setUp(() async {
      await initializeDateFormatting('bn');
      L10n.use(const Locale('bn'));
    });
    tearDown(() => L10n.use(const Locale('en')));

    testWidgets('every section lays out without overflow', (tester) async {
      _setViewport(tester, const Size(320, 640));
      await _pumpHome(tester, textScale: 1.6, locale: const Locale('bn'));
      expect(tester.takeException(), isNull);

      final destinations = find.byType(NavigationDestination);
      for (var i = 0; i < AppSection.compactNavigation.length; i++) {
        final section = AppSection.compactNavigation[i];
        await tester.tap(destinations.at(i));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: section.name);
      }
    });
  });

  testWidgets('a 768dp tablet keeps the add and record buttons beside the rail',
      (tester) async {
    // Wide enough for the rail, so there is no floating button, while the
    // page beside the rail is narrower than the compact breakpoint.
    _setViewport(tester, const Size(768, 1024));
    await _pumpHome(tester);
    expect(find.byType(NavigationBar), findsNothing, reason: 'rail layout');
    expect(find.byType(FloatingActionButton), findsNothing);

    // The rail shows icons with tooltips at this width.
    await tester.tap(find.byTooltip('Customers'));
    await tester.pumpAndSettle();
    expect(find.text('Add customer'), findsOneWidget);

    await tester.tap(find.byTooltip('Entries'));
    await tester.pumpAndSettle();
    expect(find.text('New entry'), findsOneWidget);
  });

  testWidgets('sections passed while switching are not selected on the way',
      (tester) async {
    _setViewport(tester, const Size(400, 900));
    await _pumpHome(tester);
    int selected() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    final reports = AppSection.compactNavigation.indexOf(AppSection.reports);
    final customers =
        AppSection.compactNavigation.indexOf(AppSection.customers);

    await tester.tap(find.text('Reports').last);
    await tester.pump();
    // Most of the way from the dashboard, past Customers, Entries and Dues.
    await tester.pump(const Duration(milliseconds: 80));
    expect(selected(), reports);

    // A change of mind mid-animation lands where it was tapped.
    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    expect(selected(), customers);
    expect(find.text('Bondon Store'), findsWidgets);
  });
}
