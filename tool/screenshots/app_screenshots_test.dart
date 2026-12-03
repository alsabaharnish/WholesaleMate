// Renders the main screens with made-up sample data and saves them as PNGs,
// for reviewing the design without signing in to Firebase.
//
//   flutter test tool/screenshots/app_screenshots_test.dart \
//     --dart-define=SHOTS_DIR=/some/folder
//
// Every store, customer and amount here is sample data.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wholesalemate/controller_dashboard.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/login_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _UnusedAuth extends Fake implements FirebaseAuth {}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

const _shotsDir = String.fromEnvironment('SHOTS_DIR', defaultValue: 'build/shots');

final _today = DateUtils.dateOnly(DateTime.now());
DateTime _daysAgo(int d, [int hour = 11]) =>
    _today.subtract(Duration(days: d)).add(Duration(hours: hour));

const _stores = [
  Store(
    id: 'glass',
    storeName: 'Khan Glass',
    ownerName: 'Karim Khan',
    location: 'Nawabpur, Dhaka',
    phone: '01700000000',
    status: StoreStatus.active,
  ),
  Store(
    id: 'musical',
    storeName: 'Khan Musical',
    ownerName: 'Karim Khan',
    location: 'Patuatuli, Dhaka',
    phone: '01700000001',
    status: StoreStatus.active,
  ),
];

const _customers = [
  Customer(id: 'bondon', ownerId: 'owner', shopName: 'Bondon Store', ownerName: 'Md Bondon', location: 'Mirpur 10', phone: '01711000001'),
  Customer(id: 'rahman', ownerId: 'owner', shopName: 'Rahman Traders', ownerName: 'Md Rahman', location: 'Khulna', phone: '01811000002'),
  Customer(id: 'shapla', ownerId: 'owner', shopName: 'Shapla Variety', ownerName: 'Nasrin Akter', location: 'Uttara', phone: '01911000003'),
  Customer(id: 'nur', ownerId: 'owner', shopName: 'Nur Electronics', ownerName: 'Nurul Islam', location: 'Gulistan', phone: '01611000004'),
  Customer(id: 'meghna', ownerId: 'owner', shopName: 'Meghna Hardware', ownerName: 'Abdul Kader', location: 'Narayanganj', phone: '01511000005'),
  Customer(id: 'tara', ownerId: 'owner', shopName: 'Tara Mirror House', ownerName: 'Tarek Aziz', location: 'Savar', phone: '01311000006'),
];

final _accounts = [
  StoreCustomer(storeId: 'glass', customerId: 'bondon', ownerId: 'owner', openingBalance: 12000, promiseDate: _today),
  const StoreCustomer(storeId: 'glass', customerId: 'rahman', ownerId: 'owner', openingBalance: 4500, creditLimit: 60000),
  const StoreCustomer(storeId: 'glass', customerId: 'shapla', ownerId: 'owner'),
  const StoreCustomer(storeId: 'musical', customerId: 'nur', ownerId: 'owner', openingBalance: 8000),
  const StoreCustomer(storeId: 'musical', customerId: 'bondon', ownerId: 'owner'),
  const StoreCustomer(storeId: 'glass', customerId: 'meghna', ownerId: 'owner', openingBalance: 2500),
  const StoreCustomer(storeId: 'musical', customerId: 'tara', ownerId: 'owner'),
];

int _n = 0;
LedgerTransaction _tx(String store, String customer, TransactionType type,
        double amount, DateTime date, String description) =>
    LedgerTransaction(
      id: 't${_n++}',
      ownerId: 'owner',
      storeId: store,
      customerId: customer,
      type: type,
      description: description,
      amount: amount,
      date: date,
      paymentMethod: type == TransactionType.payment ? 'Cash' : '',
    );

final _transactions = [
  _tx('glass', 'bondon', TransactionType.sell, 18500, _daysAgo(0, 10), 'Mirror glass 5mm, 20 sheets'),
  _tx('glass', 'rahman', TransactionType.payment, 15000, _daysAgo(0, 12), 'Cash collection'),
  _tx('musical', 'nur', TransactionType.sell, 42750, _daysAgo(0, 15), 'Harmonium x2, tabla set'),
  _tx('glass', 'shapla', TransactionType.sell, 7800, _daysAgo(1), 'Frosted glass'),
  _tx('glass', 'meghna', TransactionType.payment, 2500, _daysAgo(1, 14), 'bKash'),
  _tx('musical', 'tara', TransactionType.sell, 23400, _daysAgo(2), 'Guitar strings, capos'),
  _tx('glass', 'rahman', TransactionType.sell, 54200, _daysAgo(3), 'Tempered glass 10mm'),
  _tx('musical', 'bondon', TransactionType.sell, 9600, _daysAgo(5), 'Keyboard stand'),
  _tx('glass', 'bondon', TransactionType.payment, 10000, _daysAgo(6), 'Cash'),
  _tx('musical', 'nur', TransactionType.payment, 20000, _daysAgo(9), 'Bank transfer'),
  _tx('glass', 'shapla', TransactionType.sell, 12300, _daysAgo(75), 'Glass shelves'),
  _tx('glass', 'meghna', TransactionType.sell, 31000, _daysAgo(40), 'Window glass'),
  _tx('musical', 'tara', TransactionType.payment, 8000, _daysAgo(45), 'Cash'),
  _tx('glass', 'rahman', TransactionType.sell, 26000, _daysAgo(70), 'Mirror sheets'),
];

class _SampleService extends FirestoreService {
  _SampleService() : super(ownerId: 'owner', firestore: _UnusedFirestore());

  @override
  Stream<BusinessAccount?> watchBusiness() => Stream.value(const BusinessAccount(
        id: 'owner',
        businessName: 'Khan Trade',
        ownerName: 'Karim Khan',
        email: 'owner@example.com',
        phone: '01700000000',
        status: BusinessStatus.active,
      ));
  @override
  Stream<List<Customer>> watchCustomers() => Stream.value(_customers);
  @override
  Stream<List<LedgerTransaction>> watchTransactions() =>
      Stream.value(_transactions);
  @override
  Stream<List<Store>> watchStores() => Stream.value(_stores);
  @override
  Stream<List<StoreRequest>> watchStoreRequests() => Stream.value(const []);
  @override
  Stream<List<StoreCustomer>> watchStoreCustomers() => Stream.value(_accounts);
}

class _SampleController extends SystemControllerService {
  _SampleController()
      : super(firestore: _UnusedFirestore(), auth: _UnusedAuth());

  @override
  Stream<List<BusinessAccount>> watchBusinesses() => Stream.value(const [
        BusinessAccount(id: 'owner', businessName: 'Khan Trade', ownerName: 'Karim Khan', email: 'owner@example.com', phone: '01700000000', status: BusinessStatus.active),
        BusinessAccount(id: 'b2', businessName: 'Rupali Traders', ownerName: 'Rupa Das', email: 'rupa@example.com', phone: '01700000009', status: BusinessStatus.pending),
        BusinessAccount(id: 'b3', businessName: 'Sonar Bangla Wholesale', ownerName: 'Habib Ullah', email: 'habib@example.com', phone: '01700000008', status: BusinessStatus.suspended),
      ]);
  @override
  Stream<List<WholesalerInvite>> watchInvites() => Stream.value(const []);
  @override
  Stream<List<Store>> watchAllStores() => Stream.value([
        for (final store in _stores)
          Store(id: store.id, storeName: store.storeName, ownerName: store.ownerName, location: store.location, phone: store.phone, status: store.status, ownerId: 'owner'),
      ]);
  @override
  Stream<List<StoreRequest>> watchAllStoreRequests() => Stream.value(const [
        StoreRequest(id: 'r1', storeName: 'Rupali Crockery', ownerName: 'Rupa Das', location: 'Chawkbazar', phone: '01700000009', status: StoreRequestStatus.pending, ownerId: 'b2'),
      ]);
}

const _controller = AppUserProfile(
  uid: 'ctrl',
  email: 'controller@example.com',
  displayName: 'Impact Sol',
  role: AccountRole.controller,
  active: true,
);

const _profile = AppUserProfile(
  uid: 'owner',
  email: 'owner@example.com',
  displayName: 'Karim Khan',
  role: AccountRole.wholesaler,
  active: true,
  businessId: 'owner',
);

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Inter', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold', 'Black'])
      'assets/fonts/Inter-$w.ttf',
  ]);
  final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final icons = '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(icons).existsSync()) await load('MaterialIcons', [icons]);
  const bangla = '/System/Library/Fonts/KohinoorBangla.ttc';
  if (File(bangla).existsSync()) await load('Bangla', [bangla]);
}

ThemeData _withFallback(ThemeData theme) {
  TextStyle? fix(TextStyle? s) => s?.copyWith(fontFamilyFallback: const ['Bangla']);
  final t = theme.textTheme;
  return theme.copyWith(
    textTheme: t.copyWith(
      displayLarge: fix(t.displayLarge), displayMedium: fix(t.displayMedium), displaySmall: fix(t.displaySmall),
      headlineLarge: fix(t.headlineLarge), headlineMedium: fix(t.headlineMedium), headlineSmall: fix(t.headlineSmall),
      titleLarge: fix(t.titleLarge), titleMedium: fix(t.titleMedium), titleSmall: fix(t.titleSmall),
      bodyLarge: fix(t.bodyLarge), bodyMedium: fix(t.bodyMedium), bodySmall: fix(t.bodySmall),
      labelLarge: fix(t.labelLarge), labelMedium: fix(t.labelMedium), labelSmall: fix(t.labelSmall),
    ),
  );
}

final _boundary = GlobalKey();

Future<void> _save(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_shotsDir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester tester, Size size, ThemeMode mode,
    {Widget? home, Locale locale = const Locale('en')}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final service = _SampleService();
  addTearDown(service.dispose);
  await tester.pumpWidget(RepaintBoundary(
    key: _boundary,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _withFallback(AppTheme.light()),
      darkTheme: _withFallback(AppTheme.dark()),
      themeMode: mode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home ??
          HomeScreen(
            profile: _profile,
            authService: AuthService(auth: _UnusedAuth()),
            firestoreService: service,
          ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _openSection(WidgetTester tester, String label) async {
  final target = find.descendant(
    of: find.byType(NavigationBar).hitTestable().evaluate().isNotEmpty
        ? find.byType(NavigationBar)
        : find.byType(Scaffold).first,
    matching: find.text(label),
  );
  await tester.tap(target.last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('dashboard in Bangla', (tester) async {
    await initializeDateFormatting('bn');
    L10n.use(const Locale('bn'));
    addTearDown(() => L10n.use(const Locale('en')));
    debugDisableShadows = false;
    await _pump(tester, const Size(360, 1500), ThemeMode.light,
        locale: const Locale('bn'));
    await _save(tester, 'phone-bn-01-dashboard');
    debugDisableShadows = true;
  });


  for (final (name, size) in [
    ('phone', const Size(412, 915)),
    ('desktop', const Size(1440, 960)),
  ]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final tag = '$name-${mode.name}';
      testWidgets('screens $tag', (tester) async {
        // flutter_test draws shadows as solid outlines unless told otherwise.
        debugDisableShadows = false;
        await _pump(tester, size, mode);
        await _save(tester, '$tag-01-dashboard');
        for (final (i, label) in ['Customers', 'Entries', 'Dues', 'Reports'].indexed) {
          await _openSection(tester, label);
          await _save(tester, '$tag-0${i + 2}-${label.toLowerCase()}');
        }
        // A customer's ledger, opened from the customer list.
        await _openSection(tester, 'Customers');
        await tester.tap(find.text('Rahman Traders').first);
        await _save(tester, '$tag-06-ledger');
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        await _openSection(tester, 'Dashboard');
        await tester.tap(find.text('Record sale').first);
        await _save(tester, '$tag-07-new-sale');
        await tester.tap(find.text('Khan Glass').last);
        await _save(tester, '$tag-07b-sale-form');
        debugDisableShadows = true;
      });

      testWidgets('controller $tag', (tester) async {
        debugDisableShadows = false;
        await _pump(
          tester,
          size,
          mode,
          home: ControllerDashboard(
            profile: _controller,
            authService: AuthService(auth: _UnusedAuth()),
            controllerService: _SampleController(),
          ),
        );
        await _save(tester, '$tag-08-controller');
        debugDisableShadows = true;
      });

      testWidgets('sign-in $tag', (tester) async {
        debugDisableShadows = false;
        await _pump(
          tester,
          size,
          mode,
          home: LoginScreen(
            authService: AuthService(auth: _UnusedAuth()),
            registrationService: RegistrationService(
              auth: _UnusedAuth(),
              firestore: _UnusedFirestore(),
            ),
          ),
        );
        await _save(tester, '$tag-00-sign-in');
        debugDisableShadows = true;
      });
    }
  }
}
