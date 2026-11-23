import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/main.dart';
import 'package:wholesalemate/models.dart';

const _store = Store(
  id: 'glass',
  storeName: 'Khan Glass',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);

Customer _customer(String id, {String phone = '01700000000'}) => Customer(
      id: id,
      ownerId: 'owner',
      shopName: 'Shop $id',
      ownerName: 'Owner $id',
      location: 'Dhaka',
      phone: phone,
    );

void main() {
  group('search', () {
    test('Bangla digits find a number saved with ASCII digits', () {
      final customer = _customer('a', phone: '01711-381637');
      expect(normalizeSearchQuery('  ০১৭১১৩৮১  '), '01711381');
      expect(customer.matches(normalizeSearchQuery('০১৭১১৩৮১')), isTrue);
      expect(customer.matches(normalizeSearchQuery('০১৯')), isFalse);
    });
  });

  group('DigitInputFormatter', () {
    test('leaves untouched input alone, keeping the composing range', () {
      const typed = TextEditingValue(
        text: '1200',
        selection: TextSelection.collapsed(offset: 4),
        composing: TextRange(start: 0, end: 4),
      );
      expect(
        DigitInputFormatter.amount.formatEditUpdate(
          TextEditingValue.empty,
          typed,
        ),
        same(typed),
      );
    });
  });

  group('LedgerView', () {
    test('keeps customers newest first rather than in store-link order', () {
      // Customers arrive newest first; their links arrive by document id.
      final customers = [_customer('zeta'), _customer('alpha')];
      final view = LedgerView(
        stores: const [_store],
        customers: customers,
        accounts: const [
          StoreCustomer(storeId: 'glass', customerId: 'alpha'),
          StoreCustomer(storeId: 'glass', customerId: 'zeta'),
        ],
        transactions: const [],
        storeId: 'glass',
      );
      expect(view.customers.map((c) => c.id), ['zeta', 'alpha']);
    });
  });

  group('rule lengths', () {
    test('count code points like the Firestore rules, after trimming', () {
      // One Bangla conjunct is one letter on screen but three code points.
      expect('ক্ষ'.characters.length, 1);
      expect(ruleLength(' ক্ষ '), 3);
      expect(ruleLength(null), 0);
    });
  });

  group('WorkspaceRoutes', () {
    testWidgets('closes every screen opened over the home page',
        (tester) async {
      final routes = WorkspaceRoutes();
      await tester.pumpWidget(MaterialApp(
        navigatorObservers: [routes],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Statement')),
              ));
              showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('Dialog')),
              );
            },
            child: const Text('Home'),
          ),
        ),
      ));
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Dialog'), findsOneWidget);

      routes.closeAll();
      // Removed at once, with no exit animation still showing them.
      await tester.pump();
      expect(find.text('Statement'), findsNothing);
      expect(find.text('Dialog'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
