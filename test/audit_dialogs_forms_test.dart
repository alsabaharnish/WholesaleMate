import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';

const _glass = Store(
  id: 'glass',
  storeName: 'Khan Glass',
  ownerName: 'Khan',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner-1',
  shopName: 'Bondon Store',
  ownerName: 'Bondon Mia',
  location: 'Dhaka',
  phone: '01711381637',
);

Widget _launcher(Future<void> Function(BuildContext) onOpen) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => onOpen(context),
            child: const Text('Open'),
          ),
        ),
      ),
    );

Finder _field(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(TextFormField),
    );

Future<void> _type(WidgetTester tester, String label, String value) async {
  await tester.ensureVisible(_field(label).first);
  await tester.enterText(_field(label).first, value);
  await tester.pump();
}

Future<void> _openCustomerForm(
  WidgetTester tester,
  void Function(CustomerFormResult?) onResult,
) async {
  await tester.pumpWidget(_launcher((context) async {
    onResult(await showDialog<CustomerFormResult>(
      context: context,
      builder: (_) => const CustomerFormDialog(stores: [_glass]),
    ));
  }));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _fillCustomer(WidgetTester tester) async {
  await _type(tester, 'Shop name *', '  Bondon Store ');
  await _type(tester, 'Owner name *', 'Bondon Mia');
  await _type(tester, 'Business location *', 'Dhaka');
  await _type(tester, 'Mobile number *', '01711381637');
}

Future<void> _openEntryForm(
  WidgetTester tester, {
  LedgerTransaction? transaction,
  Map<String, double> dues = const {},
  void Function(LedgerTransaction?)? onResult,
}) async {
  await tester.pumpWidget(_launcher((context) async {
    final result = await showDialog<LedgerTransaction>(
      context: context,
      builder: (_) => TransactionFormDialog(
        customers: const [_bondon],
        initialType: transaction?.type ?? TransactionType.payment,
        storeId: 'glass',
        storeName: 'Khan Glass',
        initialCustomer: _bondon,
        transaction: transaction,
        dues: dues,
      ),
    );
    onResult?.call(result);
  }));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  group('phone numbers', () {
    final l10n = L10n.current;

    test('a Bangladeshi mobile number must have all 11 digits', () {
      expect(phoneNumberError(l10n, '01711381637'), isNull);
      expect(phoneNumberError(l10n, '+880 1711-381637'), isNull);
      expect(phoneNumberError(l10n, '8801711381637'), isNull);
      // One digit short or one extra is the usual slip.
      expect(phoneNumberError(l10n, '0171138163'),
          l10n.dialogBangladeshMobileLength);
      expect(phoneNumberError(l10n, '017113816377'),
          l10n.dialogBangladeshMobileLength);
      expect(phoneNumberError(l10n, '+880 171138163'),
          l10n.dialogBangladeshMobileLength);
    });

    test('a number saved with Bangla digits is still counted', () {
      // The edit form fills its fields straight from the stored record, so a
      // number saved before digits were converted on entry reaches the
      // check as ০–৯.
      expect(phoneNumberError(l10n, '০১৭১১৩৮১৬৩৭'), isNull);
      expect(phoneNumberError(l10n, '০১৭১১-৩৮১৬৩'),
          l10n.dialogBangladeshMobileLength);
    });

    test('other numbers only need a plausible length', () {
      expect(phoneNumberError(l10n, '123'), l10n.dialogMobileNumberHint);
      expect(phoneNumberError(l10n, '1234567890123456'),
          l10n.dialogPhoneTooManyDigits);
      // A Dhaka landline is fine where fewer digits are allowed.
      expect(phoneNumberError(l10n, '02-9123456', minDigits: 7), isNull);
      expect(phoneNumberError(l10n, '+44 20 7946 0958'), isNull);
    });
  });

  group('customer form', () {
    testWidgets('a mistyped bKash number is caught before saving',
        (tester) async {
      CustomerFormResult? result;
      var closed = false;
      await _openCustomerForm(tester, (value) {
        result = value;
        closed = true;
      });
      await _fillCustomer(tester);

      // Untick "same as primary" for bKash and type a short number.
      final sameAsPrimary = find.byType(CheckboxListTile).first;
      await tester.ensureVisible(sameAsPrimary);
      await tester.tap(sameAsPrimary);
      await tester.pumpAndSettle();
      final bkash = find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField && widget.controller?.text == '01711381637',
      );
      // The primary field and the revealed bKash field both hold the number.
      expect(bkash, findsNWidgets(2));
      await tester.enterText(bkash.last, '0171138');
      await tester.tap(find.text('Add customer').last);
      await tester.pumpAndSettle();

      expect(closed, isFalse);
      expect(
        find.text(L10n.current.dialogBangladeshMobileLength),
        findsOneWidget,
      );

      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextFormField && widget.controller?.text == '0171138',
        ),
        '01811000000',
      );
      await tester.tap(find.text('Add customer').last);
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.customer.bkashNumber, '01811000000');
      expect(result!.customer.whatsappNumber, '01711381637');
      // Trimmed in the result, so the confirmation names it as saved.
      expect(result!.customer.shopName, 'Bondon Store');
    });

    testWidgets('a mobile number one digit short is refused', (tester) async {
      var closed = false;
      await _openCustomerForm(tester, (_) => closed = true);
      await _fillCustomer(tester);
      await _type(tester, 'Mobile number *', '0171138163');
      await tester.tap(find.text('Add customer').last);
      await tester.pumpAndSettle();

      expect(closed, isFalse);
      expect(
        find.text(L10n.current.dialogBangladeshMobileLength),
        findsOneWidget,
      );
    });

    testWidgets('back asks before throwing away what was typed',
        (tester) async {
      var closed = false;
      CustomerFormResult? result;
      await _openCustomerForm(tester, (value) {
        closed = true;
        result = value;
      });
      await _type(tester, 'Shop name *', 'Bondon Store');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(closed, isFalse);
      expect(find.text('Add customer'), findsWidgets);
      expect(find.text('Bondon Store'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect(result, isNull);
    });

    testWidgets('an untouched form closes on back without asking',
        (tester) async {
      var closed = false;
      await _openCustomerForm(tester, (_) => closed = true);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(closed, isTrue);
    });

    testWidgets('Cancel closes at once, even with changes', (tester) async {
      var closed = false;
      await _openCustomerForm(tester, (_) => closed = true);
      await _type(tester, 'Shop name *', 'Bondon Store');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(closed, isTrue);
    });
  });

  group('entry form', () {
    testWidgets('changing the date saves the new day at local midnight',
        (tester) async {
      LedgerTransaction? result;
      final original = LedgerTransaction(
        id: 'entry-1',
        storeId: 'glass',
        customerId: _bondon.id,
        type: TransactionType.sell,
        description: 'Glass sheets',
        amount: 500,
        date: DateTime(2026, 8, 2, 15, 30),
      );
      await _openEntryForm(
        tester,
        transaction: original,
        onResult: (value) => result = value,
      );

      final dateButton = find.byIcon(Icons.edit_calendar_outlined);
      await tester.ensureVisible(dateButton);
      await tester.tap(dateButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      // Entries are stored at local midnight; entries on the same day are
      // ordered by when they were written, not by a time of day.
      expect(result!.date, DateTime(2026, 8, 5));
    });

    testWidgets('a mistyped amount says it is invalid, not zero',
        (tester) async {
      await _openEntryForm(tester);
      await tester.enterText(find.byType(TextFormField).first, '1.2.3');
      await tester.tap(find.text('Record payment'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid amount.'), findsOneWidget);
      expect(find.text('Enter an amount greater than zero.'), findsNothing);
    });

    testWidgets('pay full due fills a saveable amount, cursor at the end',
        (tester) async {
      LedgerTransaction? result;
      // An older balance can hold fractions of a poisha.
      await _openEntryForm(
        tester,
        dues: const {'bondon': 1234.567},
        onResult: (value) => result = value,
      );
      await tester.tap(find.text('Pay full due'));
      await tester.pump();

      final amount = tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!;
      expect(amount.text, '1234.57');
      expect(amount.selection, const TextSelection.collapsed(offset: 7));

      await tester.tap(find.text('Record payment'));
      await tester.pumpAndSettle();
      expect(result?.amount, 1234.57);
    });

    testWidgets('Next on the amount keyboard moves to the description',
        (tester) async {
      await _openEntryForm(tester);
      await tester.showKeyboard(find.byType(TextFormField).first);
      await tester.enterText(find.byType(TextFormField).first, '800');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      final description = find.descendant(
        of: find.byType(TextFormField).at(1),
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(description).focusNode.hasFocus,
        isTrue,
      );
    });

    testWidgets('a quick-add chip leaves the cursor after the amount',
        (tester) async {
      await _openEntryForm(tester);
      await tester.enterText(find.byType(TextFormField).first, '200');
      await tester.tap(find.byType(ActionChip).first);
      await tester.pump();

      final amount = tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!;
      expect(amount.text, '700');
      expect(amount.selection, const TextSelection.collapsed(offset: 3));
    });

    testWidgets('a tap outside asks before losing a typed amount',
        (tester) async {
      var closed = false;
      await _openEntryForm(tester, onResult: (_) => closed = true);
      await tester.enterText(find.byType(TextFormField).first, '800');
      await tester.pump();

      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(closed, isFalse);
    });

    testWidgets(
        'with the keyboard up on a small phone, the form keeps room '
        'and Save stays on screen', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);

      await _openEntryForm(tester, dues: const {'bondon': 500});

      final save = tester.getRect(
        find.ancestor(
          of: find.text('Record payment'),
          matching:
              find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
        ),
      );
      final body = tester.getRect(find.byType(SingleChildScrollView).first);
      expect(save.bottom, lessThanOrEqualTo(640 - 300));
      expect(save.height, greaterThanOrEqualTo(48));
      // Stacked buttons and a two-line header used to leave about 70px.
      expect(body.height, greaterThan(150));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a store request phone may be a landline but not a typo',
      (tester) async {
    StoreRequest? result;
    await tester.pumpWidget(_launcher((context) async {
      result = await showDialog<StoreRequest>(
        context: context,
        builder: (_) => const StoreRequestDialog(
          umbrellaName: 'Khan Trade',
          ownerName: 'Khan',
        ),
      );
    }));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await _type(tester, 'Store name *', ' Khan Musical ');
    await _type(tester, 'Store location *', 'Dhaka');
    await _type(tester, 'Store mobile number *', '0171138163');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(
        find.text(L10n.current.dialogBangladeshMobileLength), findsOneWidget);

    await _type(tester, 'Store mobile number *', '02-9123456');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    expect(result?.storeName, 'Khan Musical');
    expect(result?.phone, '02-9123456');
  });
}
