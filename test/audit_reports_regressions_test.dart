import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/app_lock.dart';
import 'package:wholesalemate/appearance.dart';
import 'package:wholesalemate/customer_message.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/reports.dart';
import 'package:wholesalemate/reports_page.dart';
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
  phone: '01712345678',
);

LedgerTransaction _entry(
  String id,
  TransactionType type,
  double amount,
  DateTime date,
) =>
    LedgerTransaction(
      id: id,
      storeId: 'glass',
      customerId: 'bondon',
      type: type,
      description: 'Stock',
      amount: amount,
      date: date,
      createdAt: date,
    );

class _Authenticator implements DeviceAuthenticator {
  bool available = true;
  bool approve = false;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return approve;
  }
}

class _Store implements AppLockStore {
  _Store(this.enabled);
  bool enabled;

  @override
  Future<bool> readEnabled() async => enabled;

  @override
  Future<void> writeEnabled(bool value) async => enabled = value;
}

void _smallPhone(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Widget _scaled(Widget home, {double textScale = 1}) => MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  group('reports', () {
    final now = DateTime(2026, 11, 23, 12);
    final entries = [
      _entry('1', TransactionType.sell, 5000, DateTime(2026, 10, 1)),
      _entry('2', TransactionType.payment, 2000, DateTime(2026, 11, 20)),
    ];

    Widget reports(DayRange range) => Scaffold(
          body: ReportsView(
            transactions: entries,
            customers: const [_customer],
            stores: const [_store],
            balances: LedgerBalances(
              const [StoreCustomer(storeId: 'glass', customerId: 'bondon')],
              entries,
            ),
            onOpenLedger: (_) {},
            now: () => now,
            initialRange: range,
          ),
        );

    // A two-month custom period, or several years by month, left each bar
    // slot under 5px on a 320px phone; the fixed 2px gap and 1.5px minimum
    // bars then overflowed every slot of the chart.
    for (final range in [
      DayRange(DateTime(2026, 9, 23), DateTime(2026, 11, 23)),
      DayRange(DateTime(2020), DateTime(2026, 11, 23)),
    ]) {
      testWidgets('the trend fits a 320px phone for ${range.dayCount} days',
          (tester) async {
        _smallPhone(tester, const Size(320, 640));
        await tester.pumpWidget(_scaled(reports(range)));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Show as list'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        expect(find.text('Sales and collections'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the period line says how many days it covers',
        (tester) async {
      await tester.pumpWidget(_scaled(reports(DayRange.day(now))));
      await tester.pumpAndSettle();
      expect(find.textContaining('· 1 day'), findsOneWidget);
      await tester.tap(find.text('Last 7 days'));
      await tester.pumpAndSettle();
      expect(find.textContaining('· 7 days'), findsOneWidget);
    });

    test('the picker reaches entries older than 2020 and fits the clock', () {
      final old = [_entry('o', TransactionType.sell, 1, DateTime(2018, 4, 9))];
      final days = pickableDays(old, now);
      expect(days.first, DateTime(2018, 4, 9));
      expect(days.last, DateTime(2026, 11, 23));

      // A phone whose clock is behind 2020 must still open the picker, and
      // a period chosen before the clock was corrected is fitted inside it.
      final wrongClock = pickableDays(
        const [],
        DateTime(2019, 6, 1, 9),
        current: DayRange(DateTime(2026, 11, 1), DateTime(2026, 11, 23)),
      );
      expect(wrongClock.first.isAfter(wrongClock.last), isFalse);
      expect(wrongClock.initial, DayRange.day(DateTime(2019, 6, 1)));
    });
  });

  group('app lock', () {
    late _Authenticator auth;
    setUp(() => auth = _Authenticator());

    AppLockController lock({bool stored = true}) => AppLockController(
          authenticator: auth,
          store: _Store(stored),
        );

    testWidgets('back does not close screens hidden under the lock',
        (tester) async {
      final controller = lock();
      await controller.load();
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => AppLockOverlay(
          controller: controller,
          onSignOut: () async {},
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Unsaved form')),
                ),
              ),
              child: const Text('Open form'),
            ),
          ),
        ),
      ));
      controller.startSession(fresh: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();

      Future<void> pressBack() async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/navigation',
          const JSONMethodCodec()
              .encodeMethodCall(const MethodCall('popRoute')),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      // Away long enough to lock again.
      controller.endSession();
      controller.startSession(fresh: false);
      await tester.pumpAndSettle();
      expect(find.text('WholesaleMate is locked'), findsOneWidget);

      await pressBack();
      expect(find.text('Unsaved form', skipOffstage: false), findsOneWidget);

      auth.approve = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved form'), findsOneWidget);

      // Unlocked, back works as before.
      await pressBack();
      expect(find.text('Unsaved form'), findsNothing);
      expect(find.text('Open form'), findsOneWidget);
    });

    test('a screen lock removed while away does not trap the owner', () async {
      final controller = lock();
      await controller.load();
      controller.startSession(fresh: false);
      expect(controller.showLock, isTrue);

      // The owner removed the phone's screen lock; every prompt now fails.
      auth.available = false;
      expect(await controller.unlock(), isFalse);
      expect(controller.showLock, isFalse);
      expect(controller.enabled, isFalse);

      // Setting a screen lock up again restores the saved choice.
      auth.available = true;
      await controller.refreshAvailability();
      expect(controller.enabled, isTrue);
    });

    test('a cancelled prompt on a working phone stays locked', () async {
      final controller = lock();
      await controller.load();
      controller.startSession(fresh: false);
      expect(await controller.unlock(), isFalse);
      expect(controller.showLock, isTrue);
      expect(controller.unlockFailed, isTrue);
    });

    testWidgets('after a failed unlock the lock screen says what to do',
        (tester) async {
      _smallPhone(tester, const Size(320, 568));
      final controller = lock();
      await controller.load();
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: AppLockOverlay(
            controller: controller,
            onSignOut: () async {},
            child: child!,
          ),
        ),
        home: const Scaffold(body: Text('Ledger')),
      ));
      controller.startSession(fresh: false);
      await tester.pumpAndSettle();
      // The automatic prompt was cancelled.
      expect(auth.prompts, 1);
      expect(find.textContaining('Not unlocked'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the lock settings sheet fits a short phone at 2x text',
        (tester) async {
      _smallPhone(tester, const Size(320, 480));
      final controller = lock(stored: false);
      await controller.load();
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: AppLockOverlay(
            controller: controller,
            onSignOut: () async {},
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppLockSettings(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the appearance sheet fits a short phone at 2x text',
      (tester) async {
    _smallPhone(tester, const Size(320, 400));
    final controller = AppearanceController();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: AppearanceScope(controller: controller, child: child!),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppearanceSettings(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Dark'), 100,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(controller.mode, ThemeMode.dark);
  });

  group('message numbers', () {
    Customer customer({String phone = '', String whatsApp = ''}) => Customer(
          id: 'c',
          shopName: 'Shop',
          ownerName: 'Owner',
          location: '',
          phone: phone,
          whatsappNumber: whatsApp,
        );

    test('Bangla digits are read, not dropped', () {
      expect(smsNumberOf(customer(phone: '০১৭১২৩৪৫৬৭৮')), '8801712345678');
      expect(
        whatsAppNumberOf(customer(whatsApp: '০১৮১১ ০০০০০০')),
        '8801811000000',
      );
    });

    test('the 00 international prefix gives one country code', () {
      expect(smsNumberOf(customer(phone: '00880 1712-345678')),
          '8801712345678');
      expect(
        customerMessageUri(
          MessageChannel.whatsApp,
          customer(phone: '+880 1712 345678'),
          'Hi',
        ).toString(),
        'https://wa.me/8801712345678?text=Hi',
      );
    });

    test('a WhatsApp field without digits falls back to the mobile', () {
      expect(
        whatsAppNumberOf(customer(phone: '01712345678', whatsApp: ' - ')),
        '8801712345678',
      );
    });
  });

  testWidgets('the statement shows its balance readably on a small phone',
      (tester) async {
    _smallPhone(tester, const Size(320, 640));
    await tester.pumpWidget(_scaled(
      StatementScreen(
        customer: _customer,
        store: _store,
        businessName: 'Khan Trade',
        openingBalance: 500,
        transactions: [
          _entry('1', TransactionType.sell, 1000, DateTime(2026, 11, 2)),
        ],
        now: () => DateTime(2026, 12, 2),
      ),
      textScale: 2,
    ));
    await tester.pumpAndSettle();
    // Above the scaled-down page, in the due colour, at a size that can be
    // read on the phone itself.
    final summary = tester
        .widgetList<Text>(find.text('৳1,500 due'))
        .where((text) => text.style?.color == AppPalette.light.sell);
    expect(summary, hasLength(1));
    expect(find.text('Closing balance'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('a PDF titled in Bangla is written', () async {
    final bytes = await buildStatementPdf((
      pages: const [],
      title: 'হিসাব বিবরণী — বন্ধন স্টোর',
      author: 'খান ট্রেড',
    ));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
