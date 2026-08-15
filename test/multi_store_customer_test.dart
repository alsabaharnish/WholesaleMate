import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';

/// The point of the multi-store model: one shared customer identity, but a
/// separate account and opening balance per store. These tests pin down what
/// the customer form hands back, because that is what the service turns into
/// `storeCustomers` documents.

const _glass = Store(
  id: 'khan-glass',
  storeName: 'Khan Glass',
  ownerName: 'Khan',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _cosmetics = Store(
  id: 'khan-cosmetics',
  storeName: 'Khan Cosmetics',
  ownerName: 'Khan',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _musical = Store(
  id: 'khan-musical',
  storeName: 'Khan Musical',
  ownerName: 'Khan',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _suspendedMusical = Store(
  id: 'khan-musical',
  storeName: 'Khan Musical',
  ownerName: 'Khan',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.suspended,
);

const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner-1',
  shopName: 'Bondon Store',
  ownerName: 'Bondon Mia',
  location: 'Dhaka',
  phone: '01711381637',
);

Widget _host({
  required List<Store> stores,
  Customer? customer,
  Map<String, StoreCustomer> accounts = const {},
  Set<String> initialStoreIds = const {},
  required void Function(CustomerFormResult?) onResult,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async {
              final result = await showDialog<CustomerFormResult>(
                context: context,
                builder: (_) => CustomerFormDialog(
                  stores: stores,
                  customer: customer,
                  accounts: accounts,
                  initialStoreIds: initialStoreIds,
                ),
              );
              onResult(result);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
}

/// Taps a store's checkbox row in the picker.
Future<void> _toggleStore(WidgetTester tester, String storeName) async {
  final tile = find.ancestor(
    of: find.text(storeName),
    matching: find.byType(CheckboxListTile),
  );
  await tester.ensureVisible(tile.first);
  await tester.tap(tile.first);
  await tester.pumpAndSettle();
}

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _fillRequired(WidgetTester tester) async {
  await _type(tester, 'Shop name *', 'Bondon Store');
  await _type(tester, 'Owner name *', 'Bondon Mia');
  await _type(tester, 'Business location *', 'Dhaka');
  await _type(tester, 'Mobile number *', '01711381637');
}

Future<void> _type(WidgetTester tester, String label, String value) async {
  final field = find.ancestor(
    of: find.text(label),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(field.first);
  await tester.enterText(field.first, value);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a single store hides the picker and is assigned implicitly',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(stores: const [_glass], onResult: (value) => result = value),
    );
    await _openForm(tester);

    // Nothing to choose between, so no picker is shown at all.
    expect(find.text('Stores'), findsNothing);
    expect(find.text('Opening due at Khan Glass'), findsOneWidget);

    await _fillRequired(tester);
    await tester.tap(find.text('Add customer').last);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.storeIds, {'khan-glass'});
  });

  testWidgets('several stores can be ticked, each with its own opening due',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _cosmetics, _musical],
        onResult: (value) => result = value,
      ),
    );
    await _openForm(tester);
    await _fillRequired(tester);

    expect(find.text('Stores'), findsOneWidget);
    await _toggleStore(tester, 'Khan Glass');
    await _toggleStore(tester, 'Khan Musical');

    // Each ticked store reveals its own opening balance field.
    await _type(tester, 'Opening due at Khan Glass', '20000');
    await _type(tester, 'Opening due at Khan Musical', '8000');
    await tester.tap(find.text('Add customer').last);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.storeIds, {'khan-glass', 'khan-musical'});
    expect(result!.openingBalanceByStore['khan-glass'], 20000);
    expect(result!.openingBalanceByStore['khan-musical'], 8000);
    // The store that was never ticked must not appear at all.
    expect(
        result!.openingBalanceByStore.containsKey('khan-cosmetics'), isFalse);
  });

  testWidgets('a customer belonging to no store is refused', (tester) async {
    CustomerFormResult? result;
    var returned = false;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _cosmetics],
        onResult: (value) {
          returned = true;
          result = value;
        },
      ),
    );
    await _openForm(tester);
    await _fillRequired(tester);
    await tester.tap(find.text('Add customer').last);
    await tester.pumpAndSettle();

    // The dialog stays open rather than creating a customer no store can see.
    expect(returned, isFalse);
    expect(result, isNull);
    expect(find.text('Choose at least one store.'), findsOneWidget);
  });

  testWidgets('editing pre-ticks the stores the customer already buys from',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _cosmetics, _musical],
        customer: _bondon,
        accounts: const {
          'khan-glass': StoreCustomer(
            storeId: 'khan-glass',
            customerId: 'bondon',
            openingBalance: 5000,
          ),
          'khan-musical': StoreCustomer(
            storeId: 'khan-musical',
            customerId: 'bondon',
          ),
        },
        onResult: (value) => result = value,
      ),
    );
    await _openForm(tester);

    // Khan Glass's saved opening balance is shown against that store only.
    expect(find.text('Opening due at Khan Glass'), findsOneWidget);
    expect(find.text('5000'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.storeIds, {'khan-glass', 'khan-musical'});
    expect(result!.openingBalanceByStore['khan-glass'], 5000);
  });

  testWidgets('unticking a store drops it from the result', (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _musical],
        customer: _bondon,
        accounts: const {
          'khan-glass': StoreCustomer(
            storeId: 'khan-glass',
            customerId: 'bondon',
            openingBalance: 5000,
          ),
          'khan-musical': StoreCustomer(
            storeId: 'khan-musical',
            customerId: 'bondon',
          ),
        },
        onResult: (value) => result = value,
      ),
    );
    await _openForm(tester);

    await _toggleStore(tester, 'Khan Musical');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    // The caller deactivates the dropped link rather than deleting it, so the
    // history recorded at Khan Musical survives.
    expect(result!.storeIds, {'khan-glass'});
  });

  testWidgets('a deactivated account starts unticked but keeps its balance',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _musical],
        customer: _bondon,
        accounts: const {
          'khan-glass': StoreCustomer(
            storeId: 'khan-glass',
            customerId: 'bondon',
            openingBalance: 5000,
          ),
          'khan-musical': StoreCustomer(
            storeId: 'khan-musical',
            customerId: 'bondon',
            openingBalance: 1200,
            active: false,
          ),
        },
        onResult: (value) => result = value,
      ),
    );
    await _openForm(tester);

    expect(find.text('Removed earlier — tick to restore'), findsOneWidget);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(result!.storeIds, {'khan-glass'});
  });

  testWidgets('a suspended store account stays visible but read-only',
      (tester) async {
    CustomerFormResult? result;
    await tester.pumpWidget(
      _host(
        stores: const [_glass, _suspendedMusical],
        customer: _bondon,
        accounts: const {
          'khan-glass': StoreCustomer(
            storeId: 'khan-glass',
            customerId: 'bondon',
          ),
          'khan-musical': StoreCustomer(
            storeId: 'khan-musical',
            customerId: 'bondon',
            openingBalance: 1200,
          ),
        },
        onResult: (value) => result = value,
      ),
    );
    await _openForm(tester);

    final openingField = find.ancestor(
      of: find.text('Opening due at Khan Musical'),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(openingField).enabled, isFalse);
    expect(
      find.text('Khan Musical is suspended, so this balance is read-only.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(result!.storeIds, {'khan-glass', 'khan-musical'});
  });
}
