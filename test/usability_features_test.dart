import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wholesalemate/appearance.dart';
import 'package:wholesalemate/customer_message.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';
import 'package:wholesalemate/theme.dart';

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01711-381637',
  whatsappNumber: '01811000000',
);

const _rahim = Customer(
  id: 'rahim',
  ownerId: 'owner',
  shopName: 'Rahim Traders',
  ownerName: 'Rahim',
  location: 'Dhaka',
  phone: '01911000000',
);

const _noNumber = Customer(
  id: 'walkin',
  ownerId: 'owner',
  shopName: 'Walk-in Shop',
  ownerName: 'Karim',
  location: 'Dhaka',
  phone: '',
);

StoreCustomer _account(
  String customerId, {
  String storeId = 'glass',
  double opening = 0,
}) =>
    StoreCustomer(
      storeId: storeId,
      customerId: customerId,
      ownerId: 'owner',
      openingBalance: opening,
    );

LedgerTransaction _entry(
  String id,
  String customerId,
  TransactionType type,
  double amount,
  DateTime date, {
  String storeId = 'glass',
  String method = '',
  String description = 'Goods',
}) =>
    LedgerTransaction(
      id: id,
      ownerId: 'owner',
      storeId: storeId,
      customerId: customerId,
      type: type,
      description: description,
      amount: amount,
      date: date,
      paymentMethod: method,
    );

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

Widget _launcher({required Future<void> Function(BuildContext) onOpen}) =>
    _host(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => onOpen(context),
          child: const Text('Open'),
        ),
      ),
    );

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  group('entry receipt', () {
    test('a sale states the amount, the date and what is now owed', () {
      final message = composeEntryReceipt(
        ownerName: 'Md Bondon',
        isSell: true,
        amount: 5000,
        date: DateTime(2026, 11, 25),
        balance: 20000,
        businessName: 'Khan Glass',
      );
      expect(message, startsWith('Assalamualaikum Md Bondon bhai,'));
      expect(message, contains('25 Nov 2026'));
      expect(message, contains('৳5,000 bikri lekha hoyeche'));
      expect(message, contains('Ekhon apnar baki ৳20,000.'));
      expect(message, endsWith('Dhonnobad,\n\nKhan Glass'));
    });

    test('a payment names its method and reports a cleared account', () {
      final message = composeEntryReceipt(
        ownerName: 'Md Bondon',
        isSell: false,
        amount: 1250.5,
        date: DateTime(2026, 11, 25),
        paymentMethod: 'bKash',
        balance: 0,
        businessName: '',
      );
      expect(message, contains('৳1,250.50 joma peyechi (bKash).'));
      expect(message, contains('kono baki nei'));
      expect(message, endsWith('Dhonnobad.'));
    });

    test('an overpayment is reported as an advance, never a negative due', () {
      final message = composeEntryReceipt(
        ownerName: 'Md Bondon',
        isSell: false,
        amount: 900,
        date: DateTime(2026, 11, 25),
        balance: -300,
        businessName: 'Khan Glass',
      );
      expect(message, contains('joma peyechi.'));
      expect(message, contains('ogrim joma ৳300.'));
      expect(message, isNot(contains('-')));
    });

    test('is written in Bangla when the app is', () async {
      await initializeDateFormatting('bn');
      L10n.use(const Locale('bn'));
      addTearDown(() => L10n.use(const Locale('en')));
      final message = composeEntryReceipt(
        ownerName: 'বন্ধন',
        isSell: false,
        amount: 1500,
        date: DateTime(2026, 11, 25),
        paymentMethod: 'Cash',
        balance: 500,
        businessName: 'Khan Glass',
      );
      expect(message, contains('৳১,৫০০ জমা পেয়েছি (নগদ)।'));
      expect(message, contains('এখন আপনার বাকি ৳৫০০।'));
    });
  });

  group('message links', () {
    test('WhatsApp uses the WhatsApp number, falling back to the mobile', () {
      expect(
        customerMessageUri(MessageChannel.whatsApp, _bondon, 'Hi there')
            .toString(),
        'https://wa.me/8801811000000?text=Hi%20there',
      );
      expect(
        customerMessageUri(MessageChannel.whatsApp, _rahim, 'Hi').toString(),
        'https://wa.me/8801911000000?text=Hi',
      );
    });

    test('SMS goes to the mobile number in international form', () {
      expect(
        customerMessageUri(
          MessageChannel.sms,
          _bondon,
          'baki ৳500',
          platform: TargetPlatform.android,
        ).toString(),
        'sms:+8801711381637?body=baki%20%E0%A7%B3500',
      );
      expect(
        customerMessageUri(
          MessageChannel.sms,
          _bondon,
          'Hi',
          platform: TargetPlatform.iOS,
        ).toString(),
        'sms:+8801711381637&body=Hi',
      );
    });

    test('there is no link without a number, or for copy and share', () {
      expect(customerMessageUri(MessageChannel.sms, _noNumber, 'Hi'), isNull);
      expect(
        customerMessageUri(MessageChannel.whatsApp, _noNumber, 'Hi'),
        isNull,
      );
      expect(customerMessageUri(MessageChannel.copy, _bondon, 'Hi'), isNull);
      expect(customerMessageUri(MessageChannel.share, _bondon, 'Hi'), isNull);
    });
  });

  group('send sheet', () {
    testWidgets('previews the message and returns the chosen channel',
        (tester) async {
      MessageChannel? chosen;
      await tester.pumpWidget(_launcher(
        onOpen: (context) async {
          chosen = await showCustomerMessageSheet(
            context,
            title: 'Payment reminder',
            message: 'Apnar baki ৳500.',
            customer: _bondon,
          );
        },
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Payment reminder'), findsOneWidget);
      expect(find.text('To Bondon Store'), findsOneWidget);
      expect(find.text('Apnar baki ৳500.'), findsOneWidget);
      expect(find.text('No number saved'), findsNothing);

      await tester.tap(find.text('SMS'));
      await tester.pumpAndSettle();
      expect(chosen, MessageChannel.sms);
    });

    testWidgets('a customer with no number can still be sent a copy',
        (tester) async {
      MessageChannel? chosen;
      await tester.pumpWidget(_launcher(
        onOpen: (context) async {
          chosen = await showCustomerMessageSheet(
            context,
            title: 'Receipt',
            message: 'Joma peyechi.',
            customer: _noNumber,
          );
        },
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // WhatsApp and SMS explain why they are unavailable and do nothing.
      expect(find.text('No number saved'), findsNWidgets(2));
      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();
      expect(chosen, isNull);
      expect(find.text('Receipt'), findsOneWidget);

      await tester.tap(find.text('Copy message'));
      await tester.pumpAndSettle();
      expect(chosen, MessageChannel.copy);
    });
  });

  group('debt ageing', () {
    final now = DateTime(2026, 11, 25, 15);

    Map<String, DueAge> agesOf(
      List<StoreCustomer> accounts,
      List<LedgerTransaction> entries,
    ) =>
        dueAges(
          transactions: entries,
          customers: const [_bondon, _rahim],
          balances: LedgerBalances(accounts, entries),
          now: now,
        );

    test('counts from the last payment at the store still owed', () {
      final ages = agesOf(
        [_account('bondon')],
        [
          _entry(
              's1', 'bondon', TransactionType.sell, 9000, DateTime(2026, 9, 1)),
          _entry('p1', 'bondon', TransactionType.payment, 2000,
              DateTime(2026, 10, 12),
              method: 'Cash'),
        ],
      );
      expect(ages['bondon']!.lastPayment, DateTime(2026, 10, 12));
      expect(ages['bondon']!.days, 44);
      expect(ages['bondon']!.needsFollowUp, isTrue);
    });

    test('a customer who never paid is aged from the first sale', () {
      final ages = agesOf(
        [_account('rahim')],
        [
          _entry('s1', 'rahim', TransactionType.sell, 4000,
              DateTime(2026, 11, 20)),
        ],
      );
      expect(ages['rahim']!.lastPayment, isNull);
      expect(ages['rahim']!.days, 5);
      expect(ages['rahim']!.needsFollowUp, isFalse);
    });

    test('the store that has waited longest speaks for the customer', () {
      final ages = agesOf(
        [_account('bondon'), _account('bondon', storeId: 'musical')],
        [
          _entry(
              's1', 'bondon', TransactionType.sell, 5000, DateTime(2026, 8, 1)),
          _entry('p1', 'bondon', TransactionType.payment, 1000,
              DateTime(2026, 11, 24),
              method: 'Cash'),
          _entry(
              's2', 'bondon', TransactionType.sell, 3000, DateTime(2026, 8, 17),
              storeId: 'musical'),
        ],
      );
      // Paid Khan Glass yesterday, but Khan Musical has waited 100 days.
      expect(ages['bondon']!.lastPayment, isNull);
      expect(ages['bondon']!.days, 100);
    });

    test('an opening balance with no entries has no age but leads the queue',
        () {
      final ages = agesOf([_account('rahim', opening: 2500)], const []);
      expect(ages['rahim']!.days, isNull);
      expect(ages['rahim']!.needsFollowUp, isTrue);
      expect(ages['rahim']!.sortDays, greaterThan(100000));
    });

    test('settled and advance accounts are left out', () {
      final ages = agesOf(
        [_account('bondon')],
        [
          _entry(
              's1', 'bondon', TransactionType.sell, 1000, DateTime(2026, 9, 1)),
          _entry('p1', 'bondon', TransactionType.payment, 1500,
              DateTime(2026, 9, 2),
              method: 'Cash'),
        ],
      );
      expect(ages, isEmpty);
    });
  });

  testWidgets('dues show how long each debt has waited and sort by it',
      (tester) async {
    _setViewport(tester, const Size(390, 900));
    final accounts = [_account('bondon'), _account('rahim')];
    final entries = [
      // Bondon owes more but paid recently; Rahim owes less and went quiet.
      _entry('s1', 'bondon', TransactionType.sell, 9000, DateTime(2026, 9, 1)),
      _entry(
          'p1', 'bondon', TransactionType.payment, 1000, DateTime(2026, 10, 12),
          method: 'Cash'),
      _entry('s2', 'rahim', TransactionType.sell, 4000, DateTime(2026, 8, 17)),
    ];
    final balances = LedgerBalances(accounts, entries);

    await tester.pumpWidget(_host(
      DuesPage(
        customers: const [_bondon, _rahim],
        balances: balances,
        ages: dueAges(
          transactions: entries,
          customers: const [_bondon, _rahim],
          balances: balances,
          now: DateTime(2026, 11, 25),
        ),
        onOpenLedger: (_) {},
        onReminder: (_, __) {},
        onCall: (_) {},
        onCollect: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Last paid 12 Oct · 44 days ago'), findsOneWidget);
    expect(
      find.text('No payment yet · owing for 100 days'),
      findsOneWidget,
    );
    expect(find.byTooltip('Send reminder'), findsNWidgets(2));
    // Highest due first by default.
    expect(
      tester.getTopLeft(find.text('Bondon Store')).dy,
      lessThan(tester.getTopLeft(find.text('Rahim Traders')).dy),
    );

    // The sort label is hidden at phone width; the icon opens the menu.
    await tester.tap(find.byIcon(Icons.swap_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Longest unpaid').last);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Rahim Traders')).dy,
      lessThan(tester.getTopLeft(find.text('Bondon Store')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sale can be saved without typing a description',
      (tester) async {
    LedgerTransaction? result;
    await tester.pumpWidget(_launcher(
      onOpen: (context) async {
        result = await showDialog<LedgerTransaction>(
          context: context,
          builder: (_) => const TransactionFormDialog(
            customers: [_bondon],
            initialType: TransactionType.sell,
            storeId: 'glass',
            storeName: 'Khan Glass',
            initialCustomer: _bondon,
          ),
        );
      },
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '2500');
    await tester.tap(find.text('Record sale'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.amount, 2500);
    // The ledger and the rules both require a description.
    expect(result!.description, 'Goods sold');
    expect(result!.toCreateMap(ownerId: 'owner')['description'], 'Goods sold');
  });

  testWidgets('a typed description is kept as written', (tester) async {
    LedgerTransaction? result;
    await tester.pumpWidget(_launcher(
      onOpen: (context) async {
        result = await showDialog<LedgerTransaction>(
          context: context,
          builder: (_) => const TransactionFormDialog(
            customers: [_bondon],
            initialType: TransactionType.sell,
            storeId: 'glass',
            storeName: 'Khan Glass',
            initialCustomer: _bondon,
          ),
        );
      },
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '800');
    await tester.enterText(fields.at(1), '  RFL mug × 20 ');
    await tester.tap(find.text('Record sale'));
    await tester.pumpAndSettle();

    expect(result!.description, 'RFL mug × 20');
  });

  group('ledger', () {
    final sale = _entry(
      'sale-1',
      'bondon',
      TransactionType.sell,
      5000,
      DateTime(2026, 11, 20),
      description: 'Glass sheets',
    );

    testWidgets('each entry offers a receipt and an edit', (tester) async {
      _setViewport(tester, const Size(390, 900));
      LedgerTransaction? shared;
      await tester.pumpWidget(_host(
        LedgerDialog(
          customer: _bondon,
          storeName: 'Khan Glass',
          openingBalance: 0,
          transactions: [sale],
          balance: 5000,
          onCall: () {},
          onWhatsApp: () {},
          onShareEntry: (entry) => shared = entry,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Glass sheets'), 300);

      await tester.tap(find.byTooltip('Entry actions'));
      await tester.pumpAndSettle();
      expect(find.text('Edit entry'), findsOneWidget);

      await tester.tap(find.text('Send receipt'));
      await tester.pumpAndSettle();
      expect(shared?.id, 'sale-1');
      // Sending a receipt leaves the ledger open.
      expect(find.text('Glass sheets'), findsOneWidget);
    });

    testWidgets('a read-only ledger still sends receipts but cannot edit',
        (tester) async {
      _setViewport(tester, const Size(390, 900));
      await tester.pumpWidget(_host(
        LedgerDialog(
          customer: _bondon,
          storeName: 'Khan Glass',
          openingBalance: 0,
          transactions: [sale],
          balance: 5000,
          canRecord: false,
          canEditEntries: false,
          onCall: () {},
          onWhatsApp: () {},
          onShareEntry: (_) {},
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Glass sheets'), 300);

      await tester.tap(find.byTooltip('Entry actions'));
      await tester.pumpAndSettle();
      expect(find.text('Send receipt'), findsOneWidget);
      expect(find.text('Edit entry'), findsNothing);
    });

    testWidgets('no reminder is offered once nothing is owed', (tester) async {
      _setViewport(tester, const Size(900, 900));
      Widget ledger(double balance) => _host(
            LedgerDialog(
              customer: _bondon,
              storeName: 'Khan Glass',
              openingBalance: 0,
              transactions: [sale],
              balance: balance,
              onCall: () {},
              onWhatsApp: () {},
            ),
          );

      await tester.pumpWidget(ledger(5000));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Send reminder'), findsOneWidget);

      await tester.pumpWidget(ledger(0));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Send reminder'), findsNothing);
    });
  });

  group('appearance', () {
    test('follows the phone until a choice is made', () async {
      final controller = AppearanceController();
      // No preference store exists in tests; loading must not throw.
      await controller.load();
      expect(controller.mode, ThemeMode.system);
    });

    test('a choice applies at once even if it cannot be saved', () async {
      final controller = AppearanceController();
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.setMode(ThemeMode.dark);
      expect(controller.mode, ThemeMode.dark);
      expect(notified, 1);

      await controller.setMode(ThemeMode.dark);
      expect(notified, 1);
    });

    testWidgets('the sheet switches the app between light and dark',
        (tester) async {
      final controller = AppearanceController();
      await tester.pumpWidget(
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: controller.mode,
            builder: (context, child) =>
                AppearanceScope(controller: controller, child: child!),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAppearanceSettings(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      Brightness brightness() =>
          Theme.of(tester.element(find.text('Open'))).brightness;
      expect(brightness(), Brightness.light);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Same as phone'), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(controller.mode, ThemeMode.dark);
      expect(brightness(), Brightness.dark);
    });
  });
}
