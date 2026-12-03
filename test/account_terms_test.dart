import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/account_terms.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01711381637',
);

const _rahim = Customer(
  id: 'rahim',
  ownerId: 'owner',
  shopName: 'Rahim Traders',
  ownerName: 'Rahim',
  location: 'Dhaka',
  phone: '01911000000',
);

const _karim = Customer(
  id: 'karim',
  ownerId: 'owner',
  shopName: 'Karim Glass',
  ownerName: 'Karim',
  location: 'Dhaka',
  phone: '01811000000',
);

final _today = DateTime(2026, 12, 2, 15, 30);

StoreCustomer _account(
  String customerId, {
  String storeId = 'glass',
  double opening = 0,
  double limit = 0,
  DateTime? promise,
}) =>
    StoreCustomer(
      storeId: storeId,
      customerId: customerId,
      ownerId: 'owner',
      openingBalance: opening,
      creditLimit: limit,
      promiseDate: promise,
    );

LedgerTransaction _payment(String customerId, double amount) =>
    LedgerTransaction(
      id: 'p-$customerId',
      ownerId: 'owner',
      storeId: 'glass',
      customerId: customerId,
      type: TransactionType.payment,
      description: 'Payment',
      amount: amount,
      date: DateTime(2026, 12, 1),
      paymentMethod: 'Cash',
    );

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// What the terms form popped with, once it has closed.
class _TermsResult {
  ({double creditLimit, DateTime? promiseDate})? value;
  bool closed = false;
}

/// Captures the single document update a service call makes.
class _UpdateFirestore extends Fake implements FirebaseFirestore {
  final updates = <String, Map<Object, Object?>>{};

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(path, this);
}

// Test-only stand-ins; Firestore marks these @sealed for production code.
// ignore: subtype_of_sealed_class
class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.path, this.store);

  @override
  final String path;
  final _UpdateFirestore store;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _Document('$path/$id', store);
}

// ignore: subtype_of_sealed_class
class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Document(this.path, this.store);

  @override
  final String path;
  final _UpdateFirestore store;

  @override
  Future<void> update(Map<Object, Object?> data) async {
    store.updates[path] = data;
  }
}

void main() {
  group('StoreCustomer terms', () {
    test('accounts saved before terms existed read as having none', () {
      final account = StoreCustomer.fromMap(const {
        'ownerId': 'owner',
        'storeId': 'glass',
        'customerId': 'bondon',
        'openingBalance': 500,
        'notes': '',
        'active': true,
      });
      expect(account.creditLimit, 0);
      expect(account.hasCreditLimit, isFalse);
      expect(account.promiseDate, isNull);
    });

    test('stored terms are read, and bad values never throw', () {
      final promised = DateTime(2026, 12, 15);
      final account = StoreCustomer.fromMap({
        'storeId': 'glass',
        'customerId': 'bondon',
        'creditLimit': 50000,
        'promiseDate': Timestamp.fromDate(promised),
      });
      expect(account.creditLimit, 50000);
      expect(account.hasCreditLimit, isTrue);
      expect(account.promiseDate, promised);

      for (final bad in [-5, 'lots', double.nan, null, true]) {
        final odd = StoreCustomer.fromMap({
          'storeId': 'glass',
          'customerId': 'bondon',
          'creditLimit': bad,
          'promiseDate': '2026-12-15',
        });
        expect(odd.creditLimit, 0, reason: '$bad');
        expect(odd.promiseDate, isNull);
      }
    });

    test('a new account and a profile edit leave the terms alone', () {
      final account =
          _account('bondon', limit: 50000, promise: DateTime(2026, 12, 15));
      expect(
        account.toCreateMap(ownerId: 'owner').keys,
        isNot(contains(anyOf('creditLimit', 'promiseDate'))),
      );
      expect(
        account.toUpdateMap().keys,
        isNot(contains(anyOf('creditLimit', 'promiseDate'))),
      );
    });

    test('the terms write holds only the terms, the day at midnight', () {
      final map = _account('bondon')
          .withTerms(
            creditLimit: 25000.5,
            promiseDate: DateTime(2026, 12, 15, 17, 45),
          )
          .toTermsMap();
      expect(map.keys, {'creditLimit', 'promiseDate', 'updatedAt'});
      expect(map['creditLimit'], 25000.5);
      expect(
        (map['promiseDate'] as Timestamp).toDate(),
        DateTime(2026, 12, 15),
      );
      expect(
        _account('bondon', promise: DateTime(2026, 12, 15))
            .withTerms(creditLimit: 0, promiseDate: null)
            .toTermsMap()['promiseDate'],
        isNull,
      );
    });

    test('copies made by the customer form keep the terms', () {
      final account =
          _account('bondon', limit: 50000, promise: DateTime(2026, 12, 15));
      final copy = account.copyWith(openingBalance: 10, notes: 'n');
      expect(copy.creditLimit, 50000);
      expect(copy.promiseDate, DateTime(2026, 12, 15));
    });
  });

  group('updateAccountTerms', () {
    test('updates only the terms of that store account', () async {
      final firestore = _UpdateFirestore();
      final service = FirestoreService(ownerId: 'owner', firestore: firestore);
      addTearDown(service.dispose);

      final outcome = await service.updateAccountTerms(
        _account('bondon', limit: 40000, promise: DateTime(2026, 12, 20)),
      );
      expect(outcome, WriteOutcome.synced);
      final written = firestore.updates['storeCustomers/glass_bondon']!;
      expect(written.keys, {'creditLimit', 'promiseDate', 'updatedAt'});
      expect(written['creditLimit'], 40000);
    });

    test('a limit the rules would refuse never reaches Firestore', () {
      final firestore = _UpdateFirestore();
      final service = FirestoreService(ownerId: 'owner', firestore: firestore);
      addTearDown(service.dispose);
      for (final limit in [-1.0, 100000000.01, 10.001, double.nan]) {
        expect(
          () => service.updateAccountTerms(_account('bondon', limit: limit)),
          throwsArgumentError,
          reason: '$limit',
        );
      }
      expect(
        () => service.updateAccountTerms(
          const StoreCustomer(storeId: '', customerId: 'bondon'),
        ),
        throwsArgumentError,
      );
      expect(firestore.updates, isEmpty);
    });
  });

  group('accountStandings', () {
    test('customers with neither a promise nor a breach are left out', () {
      final accounts = [_account('bondon', opening: 5000)];
      final standings = accountStandings(
        accounts: accounts,
        balances: LedgerBalances(accounts, const []),
        now: _today,
      );
      expect(standings, isEmpty);
    });

    test('counts calendar days to the promise, whatever the time of day', () {
      final accounts = [
        _account('bondon', opening: 5000, promise: DateTime(2026, 12, 2)),
        _account('rahim', opening: 800, promise: DateTime(2026, 12, 3)),
        _account('karim', opening: 300, promise: DateTime(2026, 11, 29)),
      ];
      final standings = accountStandings(
        accounts: accounts,
        balances: LedgerBalances(accounts, const []),
        // Late evening: tomorrow is still one day away, today still today.
        now: DateTime(2026, 12, 2, 23, 59),
      );
      expect(standings['bondon']!.daysUntilPromise, 0);
      expect(standings['bondon']!.promiseReached, isTrue);
      expect(standings['bondon']!.promiseBroken, isFalse);
      expect(standings['bondon']!.dueByToday, 5000);

      expect(standings['rahim']!.daysUntilPromise, 1);
      expect(standings['rahim']!.promiseReached, isFalse);
      expect(standings['rahim']!.dueByToday, 0);

      expect(standings['karim']!.daysUntilPromise, -3);
      expect(standings['karim']!.promiseBroken, isTrue);
      expect(standings['karim']!.dueByToday, 300);
    });

    test('a promise is kept once the account owes nothing', () {
      final accounts = [
        _account('bondon', opening: 5000, promise: DateTime(2026, 12, 1)),
        // In advance after overpaying.
        _account('rahim', opening: 100, promise: DateTime(2026, 12, 1)),
      ];
      final standings = accountStandings(
        accounts: accounts,
        balances: LedgerBalances(accounts, [
          _payment('bondon', 5000),
          _payment('rahim', 150),
        ]),
        now: _today,
      );
      expect(standings, isEmpty);
    });

    test('over the limit by the exact amount, only when above it', () {
      final accounts = [
        _account('bondon', opening: 60000.10, limit: 50000),
        _account('rahim', opening: 50000, limit: 50000),
        _account('karim', opening: 900000),
      ];
      final standings = accountStandings(
        accounts: accounts,
        balances: LedgerBalances(accounts, const []),
        now: _today,
      );
      expect(standings['bondon']!.isOverLimit, isTrue);
      expect(standings['bondon']!.overLimitBy, 10000.10);
      // Exactly at the limit is within it; no limit can never be exceeded.
      expect(standings.containsKey('rahim'), isFalse);
      expect(standings.containsKey('karim'), isFalse);
    });

    test('across stores: the earliest promise, and only the dues it covers',
        () {
      final accounts = [
        _account('bondon',
            storeId: 'glass', opening: 2000, promise: DateTime(2026, 12, 10)),
        _account('bondon',
            storeId: 'musical',
            opening: 700,
            limit: 500,
            promise: DateTime(2026, 12, 1)),
      ];
      final standing = accountStandings(
        accounts: accounts,
        balances: LedgerBalances(accounts, const []),
        now: _today,
      )['bondon']!;
      expect(standing.promiseDate, DateTime(2026, 12, 1));
      expect(standing.daysUntilPromise, -1);
      // Khan Glass promised the 10th, so only Khan Musical's 700 is due now.
      expect(standing.dueByToday, 700);
      expect(standing.overLimitBy, 200);
    });

    test('promisesToCollect totals the customers whose day has come', () {
      final accounts = [
        _account('bondon', opening: 5000, promise: DateTime(2026, 12, 2)),
        _account('rahim', opening: 800.25, promise: DateTime(2026, 11, 30)),
        _account('karim', opening: 300, promise: DateTime(2026, 12, 9)),
      ];
      final due = promisesToCollect(
        accountStandings(
          accounts: accounts,
          balances: LedgerBalances(accounts, const []),
          now: _today,
        ).values,
      );
      expect(due.customers, 2);
      expect(due.amount, 5800.25);
    });
  });

  group('dueAboveLimit', () {
    test('the due a sale would leave, only above a set limit', () {
      expect(
        dueAboveLimit(currentDue: 45000, saleAmount: 6000, creditLimit: 50000),
        51000,
      );
      expect(
        dueAboveLimit(currentDue: 45000, saleAmount: 5000, creditLimit: 50000),
        isNull,
      );
      expect(
        dueAboveLimit(currentDue: 45000, saleAmount: 6000, creditLimit: 0),
        isNull,
      );
      expect(
        dueAboveLimit(currentDue: 0.1, saleAmount: 0.2, creditLimit: 0.3),
        isNull,
        reason: 'summed exactly, 0.1 + 0.2 is not above 0.3',
      );
    });
  });

  group('promiseLabel', () {
    tearDown(() => L10n.use(const Locale('en')));

    test('English', () {
      final l10n = L10n.current;
      final day = DateTime(2026, 12, 15);
      expect(promiseLabel(l10n, day, 13), 'Promised to pay on 15 Dec 2026');
      expect(promiseLabel(l10n, day, 1), 'Promised to pay tomorrow');
      expect(promiseLabel(l10n, day, 0), 'Promised to pay today');
      expect(promiseLabel(l10n, day, -1), 'Promised date passed yesterday');
      expect(promiseLabel(l10n, day, -4), 'Promised date passed 4 days ago');
    });

    test('Bangla, with Bangla digits', () {
      L10n.use(const Locale('bn'));
      final l10n = L10n.current;
      final day = DateTime(2026, 12, 15);
      expect(promiseLabel(l10n, day, 0), 'আজ টাকা দেবেন বলেছেন');
      expect(
        promiseLabel(l10n, day, -4),
        'পরিশোধের তারিখ ৪ দিন আগে পার হয়েছে',
      );
    });
  });

  group('dues list', () {
    final accounts = [
      _account('bondon', opening: 9000, promise: DateTime(2026, 12, 20)),
      _account('rahim', opening: 4000, promise: DateTime(2026, 12, 1)),
      _account('karim', opening: 60000, limit: 50000),
    ];
    final balances = LedgerBalances(accounts, const []);
    final standings = accountStandings(
      accounts: accounts,
      balances: balances,
      now: _today,
    );

    Widget page({bool promisedOnly = false, ValueChanged<bool>? onChanged}) =>
        _host(DuesPage(
          customers: const [_bondon, _rahim, _karim],
          balances: balances,
          standings: standings,
          promisedOnly: promisedOnly,
          onPromisedOnlyChanged: onChanged,
          onOpenLedger: (_) {},
          onReminder: (_, __) {},
          onCall: (_) {},
          onCollect: (_) {},
        ));

    testWidgets('each card says what was promised and who is over the limit',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      expect(find.text('Promised to pay on 20 Dec 2026'), findsOneWidget);
      expect(find.text('Promised date passed yesterday'), findsOneWidget);
      expect(find.text('৳10,000 over the limit'), findsOneWidget);
      expect(find.text('Promised by today (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the promised filter is the parent\'s to switch',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      final changes = <bool>[];
      await tester.pumpWidget(page(onChanged: changes.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promised by today (1)'));
      expect(changes, [true]);

      await tester.pumpWidget(page(promisedOnly: true, onChanged: changes.add));
      await tester.pumpAndSettle();
      expect(find.text('Rahim Traders'), findsOneWidget);
      expect(find.text('Bondon Store'), findsNothing);
      expect(find.text('Karim Glass'), findsNothing);
    });

    testWidgets('sorting by promised date puts the missed promise first',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      // Highest due first to begin with.
      expect(
        tester.getTopLeft(find.text('Karim Glass')).dy,
        lessThan(tester.getTopLeft(find.text('Rahim Traders')).dy),
      );

      await tester.tap(find.byTooltip('Sort'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promised date').last);
      await tester.pumpAndSettle();

      final rahim = tester.getTopLeft(find.text('Rahim Traders')).dy;
      final bondon = tester.getTopLeft(find.text('Bondon Store')).dy;
      final karim = tester.getTopLeft(find.text('Karim Glass')).dy;
      expect(rahim, lessThan(bondon));
      expect(bondon, lessThan(karim), reason: 'no promise goes last');
    });

    testWidgets('stays within a 320px phone at large text', (tester) async {
      _setViewport(tester, const Size(320, 1600));
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 1600),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: DuesPage(
              customers: const [_bondon, _rahim, _karim],
              balances: balances,
              standings: standings,
              onPromisedOnlyChanged: (_) {},
              onOpenLedger: (_) {},
              onReminder: (_, __) {},
              onCall: (_) {},
              onCollect: (_) {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('dashboard', () {
    Widget dashboard(({int customers, double amount}) due,
            {VoidCallback? onOpen}) =>
        _host(DashboardPage(
          ownerName: 'Arif Khan',
          businessName: 'Khan Trade',
          customers: const [_bondon],
          transactions: const [],
          balances: LedgerBalances(const [], const []),
          storePerformance: const [],
          storeNames: const {},
          scopeLabel: 'Khan Glass',
          promisesDue: due,
          onOpenPromisedDues: onOpen,
          onAddCustomer: () {},
          onAddTransaction: (_) {},
          onOpenLedger: (_) {},
          onOpenSection: (_) {},
          onOpenCalculator: () {},
        ));

    testWidgets('names today\'s promised payments and opens them',
        (tester) async {
      _setViewport(tester, const Size(420, 1600));
      var opened = 0;
      await tester.pumpWidget(
        dashboard((customers: 2, amount: 5800.25), onOpen: () => opened++),
      );
      await tester.pumpAndSettle();

      expect(find.text('Promised payments to collect'), findsOneWidget);
      expect(
        find.text('2 customers promised to pay by today · ৳5,800.25'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('promises-due-card')));
      expect(opened, 1);
    });

    testWidgets('says nothing when no promise has come due', (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await tester.pumpWidget(dashboard((customers: 0, amount: 0)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('promises-due-card')), findsNothing);
    });
  });

  group('ledger terms card', () {
    Future<LedgerAction?> open(
      WidgetTester tester, {
      double limit = 0,
      DateTime? promise,
      double balance = 60000,
      bool canRecord = true,
    }) async {
      LedgerAction? result;
      await tester.pumpWidget(_host(Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async => result = await showDialog<LedgerAction>(
              context: context,
              builder: (_) => LedgerDialog(
                customer: _bondon,
                storeName: 'Khan Glass',
                openingBalance: balance < 0 ? 0 : balance,
                transactions: const [],
                balance: balance,
                creditLimit: limit,
                promiseDate: promise,
                canRecord: canRecord,
                now: () => _today,
                onCall: () {},
                onWhatsApp: () {},
              ),
            ),
            child: const Text('Open ledger'),
          ),
        ),
      )));
      await tester.tap(find.text('Open ledger'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('shows the limit, the breach and the promise', (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await open(tester, limit: 50000, promise: DateTime(2026, 12, 2));
      expect(find.text('Limit ৳50,000'), findsOneWidget);
      expect(find.text('৳10,000 over the limit'), findsOneWidget);
      expect(find.text('Promised to pay today'), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);
    });

    testWidgets('with nothing set it offers to set them', (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await open(tester);
      expect(find.text('No limit'), findsOneWidget);
      expect(find.text('No date set'), findsOneWidget);
      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();
      expect(find.byType(LedgerDialog), findsNothing);
    });

    testWidgets('a read-only ledger shows set terms without the button',
        (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await open(tester, limit: 50000, canRecord: false);
      expect(find.text('Limit ৳50,000'), findsOneWidget);
      expect(find.text('Change'), findsNothing);
    });

    testWidgets('a read-only ledger with no terms hides the card',
        (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await open(tester, canRecord: false);
      expect(find.text('Limit and promised date'), findsNothing);
    });

    testWidgets('a settled account shows the date without calling it missed',
        (tester) async {
      _setViewport(tester, const Size(420, 1600));
      await open(tester, promise: DateTime(2026, 11, 1), balance: 0);
      expect(find.text('01 Nov 2026'), findsOneWidget);
      expect(find.textContaining('passed'), findsNothing);
    });
  });

  group('terms form', () {
    Future<_TermsResult> open(
      WidgetTester tester, {
      double limit = 0,
      DateTime? promise,
    }) async {
      final holder = _TermsResult();
      await tester.pumpWidget(_host(Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async {
              holder.value = await showDialog<
                  ({double creditLimit, DateTime? promiseDate})>(
                context: context,
                builder: (_) => AccountTermsDialog(
                  shopName: 'Bondon Store',
                  storeName: 'Khan Glass',
                  creditLimit: limit,
                  promiseDate: promise,
                  now: () => _today,
                ),
              );
              holder.closed = true;
            },
            child: const Text('Open terms'),
          ),
        ),
      )));
      await tester.tap(find.text('Open terms'));
      await tester.pumpAndSettle();
      return holder;
    }

    testWidgets('saves a typed limit and a shortcut date', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      final result = await open(tester);
      expect(find.text('Bondon Store · Khan Glass'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '৫০০০০');
      await tester.pump();
      expect(find.text('Fifty thousand taka only'), findsOneWidget);
      await tester.tap(find.text('In 7 days'));
      await tester.pump();
      expect(find.text('09 Dec 2026'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result.closed, isTrue);
      expect(result.value!.creditLimit, 50000);
      expect(result.value!.promiseDate, DateTime(2026, 12, 9));
    });

    testWidgets('clearing both gives no limit and no date', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      final result =
          await open(tester, limit: 50000, promise: DateTime(2026, 11, 20));
      // A promise that has already passed opens without complaint.
      expect(find.text('20 Nov 2026'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '');
      await tester.tap(find.text('Clear date'));
      await tester.pump();
      expect(find.text('No date set'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result.closed, isTrue);
      expect(result.value!.creditLimit, 0);
      expect(result.value!.promiseDate, isNull);
    });

    testWidgets('refuses a limit the rules would refuse', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      final result = await open(tester);

      for (final bad in ['100000001', '10.005', '1.2.3']) {
        await tester.enterText(find.byType(TextFormField), bad);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.byType(AccountTermsDialog), findsOneWidget, reason: bad);
      }
      expect(result.closed, isFalse);
    });

    testWidgets('a tap outside asks before losing what was typed',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      final result = await open(tester);

      // Untouched, it simply closes.
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(result.closed, isTrue);

      final edited = await open(tester);
      await tester.enterText(find.byType(TextFormField), '5000');
      await tester.pump();
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(edited.closed, isFalse);
    });

    testWidgets(
        'on a phone held sideways with the keyboard up, the fields and '
        'Save can still be reached', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(780, 360);
      tester.view.viewInsets = const FakeViewPadding(bottom: 180);
      addTearDown(tester.view.reset);

      await open(tester, limit: 50000);
      expect(tester.takeException(), isNull);

      // Body and buttons scroll together, so Save can be brought on screen.
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      final save = tester.getRect(find.text('Save'));
      expect(save.bottom, lessThanOrEqualTo(360 - 180));
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a 320px phone at 2x text', (tester) async {
      _setViewport(tester, const Size(320, 700));
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AccountTermsDialog(
                    shopName: 'Bondon Store',
                    storeName: 'Khan Glass',
                    creditLimit: 50000,
                    promiseDate: DateTime(2026, 12, 9),
                    now: () => _today,
                  ),
                ),
                child: const Text('Open terms'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open terms'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountTermsDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('sale form', () {
    Future<void> open(
      WidgetTester tester, {
      TransactionType type = TransactionType.sell,
    }) async {
      await tester.pumpWidget(_host(Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () => showDialog<LedgerTransaction>(
              context: context,
              builder: (_) => TransactionFormDialog(
                customers: const [_bondon],
                initialType: type,
                storeId: 'glass',
                storeName: 'Khan Glass',
                initialCustomer: _bondon,
                dues: const {'bondon': 45000},
                creditLimits: const {'bondon': 50000},
              ),
            ),
            child: const Text('Open form'),
          ),
        ),
      )));
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
    }

    final amountField = find.widgetWithText(TextFormField, 'Amount *');
    const words = ValueKey('amount-in-words');
    const warning = ValueKey('credit-limit-warning');

    testWidgets('spells the amount out as it is typed', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await open(tester);
      expect(find.byKey(words), findsNothing);

      await tester.enterText(amountField, '125000');
      await tester.pump();
      expect(
          find.text('One lakh twenty-five thousand taka only'), findsOneWidget);

      // Not a usable figure: say nothing rather than something wrong.
      await tester.enterText(amountField, '12.345');
      await tester.pump();
      expect(find.byKey(words), findsNothing);
    });

    testWidgets('the quick-add chips update the words too', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await open(tester);
      await tester.tap(find.text('+৳1,000'));
      await tester.pump();
      expect(find.text('One thousand taka only'), findsOneWidget);
    });

    testWidgets('warns when a sale goes past the limit, and still saves',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await open(tester);

      await tester.enterText(amountField, '5000');
      await tester.pump();
      expect(find.byKey(warning), findsNothing, reason: 'exactly at the limit');

      await tester.enterText(amountField, '6000');
      await tester.pump();
      expect(
        find.text(
          'This sale takes the due to ৳51,000, above the ৳50,000 credit limit.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Record sale'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionFormDialog), findsNothing);
    });

    testWidgets('a payment never warns about the limit', (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await open(tester, type: TransactionType.payment);
      await tester.enterText(amountField, '90000');
      await tester.pump();
      expect(find.byKey(warning), findsNothing);
    });

    testWidgets('offers Rocket and Upay among the payment methods',
        (tester) async {
      _setViewport(tester, const Size(420, 1400));
      await open(tester, type: TransactionType.payment);
      await tester.ensureVisible(find.text('Cash'));
      await tester.tap(find.text('Cash'));
      await tester.pumpAndSettle();
      for (final method in ['bKash', 'Nagad', 'Rocket', 'Upay', 'Cheque']) {
        expect(find.text(method), findsWidgets, reason: method);
      }
    });
  });
}
