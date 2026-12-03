import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/login_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/theme.dart';
import 'package:wholesalemate/widgets.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  group('EmptyState', () {
    testWidgets('renders the title, message and optional action',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _host(
          EmptyState(
            icon: Icons.storefront_outlined,
            title: 'No customers yet',
            message: 'Add the retail shops you supply.',
            action: FilledButton(
              onPressed: () => tapped = true,
              child: const Text('Add customer'),
            ),
          ),
        ),
      );

      expect(find.text('No customers yet'), findsOneWidget);
      expect(find.text('Add the retail shops you supply.'), findsOneWidget);

      await tester.tap(find.text('Add customer'));
      expect(tapped, isTrue);
    });
  });

  group('ErrorStateView', () {
    testWidgets('explains permission failures instead of dumping the error',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const ErrorStateView(
            error: 'PERMISSION_DENIED: Missing or insufficient permissions',
          ),
        ),
      );

      expect(find.text('You do not have access to this data'), findsOneWidget);
      expect(find.textContaining('PERMISSION_DENIED'), findsNothing);
    });

    testWidgets('offers a retry when a handler is supplied', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        _host(ErrorStateView(error: 'boom', onRetry: () => retried = true)),
      );

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });
  });

  group('showAppMessage', () {
    testWidgets('honours the timeout even when an action is present',
        (tester) async {
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppMessage(
                context,
                'Customer marked inactive.',
                tone: MessageTone.success,
                actionLabel: 'Undo',
                onAction: () {},
                duration: const Duration(milliseconds: 200),
              ),
              child: const Text('change status'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('change status'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      expect(find.text('Customer marked inactive.'), findsOneWidget);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.persist, isFalse);
      expect(snackBar.duration, const Duration(milliseconds: 200));

      await tester.pump(const Duration(milliseconds: 201));
      await tester.pumpAndSettle();
      expect(find.text('Customer marked inactive.'), findsNothing);
    });
  });

  group('StatCard', () {
    testWidgets('shows the value and reports taps', (tester) async {
      var opened = false;
      await tester.pumpWidget(
        _host(
          StatCard(
            label: 'Outstanding due',
            value: '৳12,500',
            helper: 'Across all customers',
            icon: Icons.account_balance_wallet_outlined,
            color: const Color(0xFFD03B4C),
            onTap: () => opened = true,
          ),
        ),
      );

      expect(find.text('৳12,500'), findsOneWidget);
      await tester.tap(find.byType(StatCard));
      expect(opened, isTrue);
    });
  });

  group('AppSearchField', () {
    testWidgets('debounces changes and clears on demand', (tester) async {
      final seen = <String>[];
      await tester.pumpWidget(
        _host(
          AppSearchField(
            hintText: 'Search',
            debounce: const Duration(milliseconds: 100),
            onChanged: seen.add,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'iqb');
      await tester.pump(const Duration(milliseconds: 40));
      expect(seen, isEmpty, reason: 'should not fire before the debounce');

      await tester.pump(const Duration(milliseconds: 100));
      expect(seen, ['iqb']);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(seen.last, isEmpty);
    });

    testWidgets('reports programmatic controller changes', (tester) async {
      final controller = TextEditingController(text: 'old store search');
      addTearDown(controller.dispose);
      final seen = <String>[];
      await tester.pumpWidget(
        _host(
          AppSearchField(
            controller: controller,
            hintText: 'Search',
            debounce: const Duration(milliseconds: 100),
            onChanged: seen.add,
          ),
        ),
      );

      controller.clear();
      await tester.pump();
      expect(find.byTooltip('Clear search'), findsNothing);
      expect(seen, isEmpty, reason: 'external changes still use the debounce');

      await tester.pump(const Duration(milliseconds: 101));
      expect(seen, ['']);
    });
  });

  group('confirmAction', () {
    testWidgets('returns the user decision', (tester) async {
      late bool result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await confirmAction(
                    context,
                    title: 'Suspend wholesaler?',
                    message: 'They lose access until reactivated.',
                    confirmLabel: 'Suspend',
                    destructive: true,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Suspend wholesaler?'), findsOneWidget);

      await tester.tap(find.text('Suspend'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

  group('DeveloperCredit', () {
    test('carries the exact contact address', () {
      // Pinned so a stray edit cannot silently break the mailto link.
      expect(DeveloperCredit.developerName, 'Impact Sol');
      expect(DeveloperCredit.developerEmail, 'connect@impact-sol.com');
    });

    testWidgets('shows the credit with a tappable name', (tester) async {
      await tester.pumpWidget(_host(const DeveloperCredit()));

      expect(find.textContaining('A product of'), findsOneWidget);
      expect(find.text('Impact Sol'), findsOneWidget);

      // The name is the tap target that opens the mail client.
      final tappable = find.ancestor(
        of: find.text('Impact Sol'),
        matching: find.byType(InkWell),
      );
      expect(tappable, findsOneWidget);
      expect(tester.widget<InkWell>(tappable).onTap, isNotNull);

      // The address is discoverable on hover/long-press without leaving it
      // permanently on screen.
      expect(
        find.byTooltip('connect@impact-sol.com'),
        findsOneWidget,
      );
    });
  });

  group('LedgerTransaction.byNewest', () {
    test('sorts by business date, not by write time', () {
      final backdated = LedgerTransaction(
        id: 'backdated',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'Sale entered late',
        amount: 100,
        date: DateTime(2026, 7, 1),
        createdAt: DateTime(2026, 8, 2),
      );
      final recent = LedgerTransaction(
        id: 'recent',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'Sale entered on time',
        amount: 100,
        date: DateTime(2026, 8, 1),
        createdAt: DateTime(2026, 8, 1),
      );

      final items = [backdated, recent]..sort(LedgerTransaction.byNewest);
      expect(items.first.id, 'recent');
    });

    test('breaks ties on the same day with the newest write first', () {
      final first = LedgerTransaction(
        id: 'first',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'First',
        amount: 100,
        date: DateTime(2026, 8, 1),
        createdAt: DateTime(2026, 8, 1, 9),
      );
      final second = LedgerTransaction(
        id: 'second',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.payment,
        description: 'Second',
        amount: 50,
        date: DateTime(2026, 8, 1),
        createdAt: DateTime(2026, 8, 1, 17),
      );

      final items = [first, second]..sort(LedgerTransaction.byNewest);
      expect(items.first.id, 'second');
    });

    test('puts legacy entries without a write timestamp last', () {
      final timestamped = LedgerTransaction(
        id: 'timestamped',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'Timestamped',
        amount: 100,
        date: DateTime(2026, 8, 1),
        createdAt: DateTime(2026, 8, 1, 9),
      );
      final legacy = LedgerTransaction(
        id: 'legacy',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'Legacy',
        amount: 100,
        date: DateTime(2026, 8, 1),
      );

      final items = [legacy, timestamped]..sort(LedgerTransaction.byNewest);
      expect(items.map((item) => item.id), ['timestamped', 'legacy']);
    });

    test('an entry saved offline sorts as the newest of its day', () {
      final synced = LedgerTransaction(
        id: 'synced',
        storeId: 's1',
        customerId: 'c1',
        type: TransactionType.sell,
        description: 'Synced',
        amount: 100,
        date: DateTime(2026, 8, 1),
        createdAt: DateTime(2026, 8, 1, 17),
      );
      final pending = LedgerTransaction.fromMap(
        id: 'pending',
        data: {
          'type': 'sell',
          'amount': 50,
          'date': Timestamp.fromDate(DateTime(2026, 8, 1)),
          'createdAt': null,
        },
        pendingWriteTime: DateTime(2026, 8, 2, 9),
      );

      final items = [synced, pending]..sort(LedgerTransaction.byNewest);
      expect(items.map((item) => item.id), ['pending', 'synced']);
    });
  });
}
