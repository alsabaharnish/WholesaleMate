import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';

const _activeCustomer = Customer(
  id: 'customer-active',
  ownerId: 'owner-1',
  shopName: 'Active Store',
  ownerName: 'Active Owner',
  location: 'Dhaka',
  phone: '01700000000',
);

const _inactiveCustomer = Customer(
  id: 'customer-inactive',
  ownerId: 'owner-1',
  shopName: 'Archived Store',
  ownerName: 'Archived Owner',
  location: 'Dhaka',
  phone: '01800000000',
  active: false,
);

Widget _launcher({required Future<void> Function(BuildContext) onOpen}) {
  return MaterialApp(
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
}

Finder _fieldWithText(String text) => find.byWidgetPredicate(
      (widget) => widget is TextFormField && widget.controller?.text == text,
    );

void main() {
  testWidgets('entry edit prefills values and preserves immutable metadata',
      (tester) async {
    final createdAt = DateTime(2026, 8, 1, 9);
    final updatedAt = DateTime(2026, 8, 2, 10);
    final original = LedgerTransaction(
      id: 'entry-42',
      ownerId: 'owner-1',
      storeId: 'store-1',
      customerId: _inactiveCustomer.id,
      type: TransactionType.payment,
      description: 'Payment received',
      amount: 1250.50,
      date: DateTime(2026, 8, 2),
      paymentMethod: 'bKash',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
    LedgerTransaction? result;

    await tester.pumpWidget(
      _launcher(
        onOpen: (context) async {
          result = await showDialog<LedgerTransaction>(
            context: context,
            builder: (_) => TransactionFormDialog(
              customers: const [_activeCustomer, _inactiveCustomer],
              initialType: TransactionType.payment,
              storeId: 'store-1',
              storeName: 'Khan Glass',
              initialCustomer: _inactiveCustomer,
              transaction: original,
              dues: const {'customer-inactive': 800},
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Edit payment'), findsOneWidget);
    expect(find.text('Archived Store (Inactive)'), findsWidgets);
    final amountFinder = _fieldWithText('1250.5');
    final amountField = tester.widget<TextFormField>(amountFinder);
    expect(amountField.controller?.text, '1250.5');
    final descriptionFinder = _fieldWithText('Payment received');
    final descriptionField = tester.widget<TextFormField>(descriptionFinder);
    expect(descriptionField.controller?.text, 'Payment received');

    await tester.enterText(amountFinder, '900.25');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.id, original.id);
    expect(result!.ownerId, original.ownerId);
    expect(result!.customerId, original.customerId);
    expect(result!.createdAt, createdAt);
    expect(result!.updatedAt, updatedAt);
    expect(result!.amount, 900.25);
  });

  testWidgets('an edit that keeps the day writes the stored date back exactly',
      (tester) async {
    // Dhaka midnight on 3 August read on a device set to UTC: 2 August,
    // 18:00. Re-reading it as this device's midnight would save it as
    // 2 August and move the entry a day in Dhaka.
    final stored = DateTime(2026, 8, 2, 18);
    final original = LedgerTransaction(
      id: 'entry-tz',
      ownerId: 'owner-1',
      storeId: 'store-1',
      customerId: _activeCustomer.id,
      type: TransactionType.sell,
      description: 'Rice',
      amount: 500,
      date: stored,
    );
    LedgerTransaction? result;

    await tester.pumpWidget(
      _launcher(
        onOpen: (context) async {
          result = await showDialog<LedgerTransaction>(
            context: context,
            builder: (_) => TransactionFormDialog(
              customers: const [_activeCustomer],
              initialType: TransactionType.sell,
              storeId: 'store-1',
              storeName: 'Khan Glass',
              initialCustomer: _activeCustomer,
              transaction: original,
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(_fieldWithText('500'), '650');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.amount, 650);
    expect(result!.date, stored);
    expect(result!.toUpdateMap()['date'], Timestamp.fromDate(stored));
  });

  testWidgets('a new entry is dated at local midnight', (tester) async {
    LedgerTransaction? result;
    await tester.pumpWidget(
      _launcher(
        onOpen: (context) async {
          result = await showDialog<LedgerTransaction>(
            context: context,
            builder: (_) => const TransactionFormDialog(
              customers: [_activeCustomer],
              initialType: TransactionType.sell,
              storeId: 'store-1',
              storeName: 'Khan Glass',
              initialCustomer: _activeCustomer,
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '120');
    await tester.tap(find.text('Record sale'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.date, DateUtils.dateOnly(DateTime.now()));
  });

  testWidgets('editing a customer cannot silently reactivate it',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _launcher(
        onOpen: (context) async {
          result = await showDialog<CustomerFormResult>(
            context: context,
            builder: (_) => const CustomerFormDialog(
              customer: _inactiveCustomer,
              stores: [
                Store(
                  id: 'store-1',
                  storeName: 'Khan Glass',
                  ownerName: 'Khan',
                  location: 'Dhaka',
                  phone: '01700000000',
                  status: StoreStatus.active,
                ),
              ],
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Edit customer'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.customer.id, _inactiveCustomer.id);
    expect(result!.customer.ownerId, _inactiveCustomer.ownerId);
    expect(result!.customer.isActive, isFalse);
  });

  testWidgets('entry amount rejects hidden extra decimal precision',
      (tester) async {
    await tester.pumpWidget(
      _launcher(
        onOpen: (context) async {
          await showDialog<LedgerTransaction>(
            context: context,
            builder: (_) => const TransactionFormDialog(
              customers: [_activeCustomer],
              initialType: TransactionType.sell,
              storeId: 'store-1',
              storeName: 'Khan Glass',
              initialCustomer: _activeCustomer,
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '10.009');
    await tester.enterText(fields.at(1), 'Goods');
    await tester.tap(find.text('Record sale'));
    await tester.pump();

    expect(find.text('Use no more than 2 decimal places.'), findsOneWidget);
    expect(find.text('Record a sale'), findsOneWidget);
  });
  for (final date in [
    DateTime(2019, 8, 1),
    DateTime.now().add(const Duration(days: 365))
  ]) {
    testWidgets('date picker preserves an existing out-of-range entry: $date',
        (tester) async {
      final original = LedgerTransaction(
        id: 'legacy-date',
        storeId: 'store-1',
        customerId: _activeCustomer.id,
        type: TransactionType.sell,
        description: 'Historical goods',
        amount: 100,
        date: date,
      );
      await tester.pumpWidget(
        _launcher(
          onOpen: (context) async {
            await showDialog<LedgerTransaction>(
              context: context,
              builder: (_) => TransactionFormDialog(
                customers: const [_activeCustomer],
                initialType: TransactionType.sell,
                storeId: 'store-1',
                storeName: 'Khan Glass',
                transaction: original,
              ),
            );
          },
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final dateButton = find.byIcon(Icons.edit_calendar_outlined);
      await tester.ensureVisible(dateButton);
      await tester.tap(dateButton);
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
