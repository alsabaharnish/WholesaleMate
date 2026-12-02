import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01711381637',
);

/// A phone held sideways: wide, and short even before the keyboard opens.
void _landscapePhone(WidgetTester tester, {double keyboard = 0}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(780, 360);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
}

Widget _launcher(Future<void> Function(BuildContext context) open) =>
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => open(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets(
      'the entry form stays usable on a phone held sideways with the '
      'keyboard up', (tester) async {
    _landscapePhone(tester, keyboard: 180);
    await tester.pumpWidget(_launcher(
      (context) => showDialog<LedgerTransaction>(
        context: context,
        builder: (_) => const TransactionFormDialog(
          customers: [_bondon],
          initialType: TransactionType.sell,
          storeId: 'glass',
          storeName: 'Khan Glass',
          initialCustomer: _bondon,
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // The amount field has room to show, not a zero-height sliver.
    final amount = tester.getRect(
      find.widgetWithText(TextFormField, 'Amount *'),
    );
    expect(amount.height, greaterThan(40));

    await tester.ensureVisible(find.text('Record sale'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Record sale')).bottom,
      lessThanOrEqualTo(360 - 180),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the store request form shows its example name in Bangla',
      (tester) async {
    L10n.use(const Locale('bn'));
    addTearDown(() => L10n.use(const Locale('en')));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_launcher(
      (context) => showDialog<StoreRequest>(
        context: context,
        builder: (_) => const StoreRequestDialog(
          umbrellaName: 'Khan Trade',
          ownerName: 'Khan',
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('খান গ্লাস'), findsOneWidget);
    expect(find.text('Khan Glass'), findsNothing);
  });

  testWidgets('every language can be reached on a phone held sideways',
      (tester) async {
    _landscapePhone(tester);
    final controller = LocaleController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(LocaleScope(
      controller: controller,
      child: _launcher(showLanguageSettings),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('বাংলা'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(controller.language, AppLanguage.bangla);
    expect(tester.takeException(), isNull);
  });
}
