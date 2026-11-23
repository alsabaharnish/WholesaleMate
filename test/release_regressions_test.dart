import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _UnusedAuth extends Fake implements FirebaseAuth {}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

/// Serves fixed ledger data and records new entries instead of writing them.
class _LedgerService extends FirestoreService {
  _LedgerService({required this.accounts})
      : super(ownerId: 'owner', firestore: _UnusedFirestore());

  final List<StoreCustomer> accounts;
  final created = <LedgerTransaction>[];

  @override
  Stream<BusinessAccount?> watchBusiness() => Stream.value(null);
  @override
  Stream<List<Customer>> watchCustomers() => Stream.value(const [_bondon]);
  @override
  Stream<List<LedgerTransaction>> watchTransactions() => Stream.value(const []);
  @override
  Stream<List<Store>> watchStores() => Stream.value(const [_glass, _musical]);
  @override
  Stream<List<StoreRequest>> watchStoreRequests() => Stream.value(const []);
  @override
  Stream<List<StoreCustomer>> watchStoreCustomers() => Stream.value(accounts);
  @override
  Future<WriteOutcome> createTransaction(LedgerTransaction transaction) async {
    created.add(transaction);
    return WriteOutcome.synced;
  }
}

const _glass = Store(
  id: 'glass',
  storeName: 'Khan Glass',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _musical = Store(
  id: 'musical',
  storeName: 'Khan Musical',
  ownerName: 'Owner',
  location: 'Dhaka',
  phone: '01700000000',
  status: StoreStatus.active,
);
const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01700000000',
);

Future<_LedgerService> _openDues(
  WidgetTester tester,
  List<StoreCustomer> accounts,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final service = _LedgerService(accounts: accounts);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: HomeScreen(
      profile: const AppUserProfile(
        uid: 'owner',
        email: 'owner@example.com',
        displayName: 'Owner',
        role: AccountRole.wholesaler,
        active: true,
        businessId: 'owner',
      ),
      authService: AuthService(auth: _UnusedAuth()),
      firestoreService: service,
    ),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dues').last);
  await tester.pumpAndSettle();
  return service;
}

void main() {
  testWidgets('collect never moves a due into a store that is not owed',
      (tester) async {
    // Bondon owes Khan Glass but was removed from it, and is active at Khan
    // Musical with nothing owed there.
    final service = await _openDues(tester, const [
      StoreCustomer(
        storeId: 'glass',
        customerId: 'bondon',
        ownerId: 'owner',
        openingBalance: 5000,
        active: false,
      ),
      StoreCustomer(storeId: 'musical', customerId: 'bondon', ownerId: 'owner'),
    ]);

    await tester.tap(find.text('Collect').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Reduces the balance at Khan Musical'),
        findsNothing);
    expect(find.textContaining('due is at Khan Glass'), findsOneWidget);
    expect(service.created, isEmpty);
  });

  testWidgets('collect records the payment at the store that is owed',
      (tester) async {
    final service = await _openDues(tester, const [
      StoreCustomer(storeId: 'glass', customerId: 'bondon', ownerId: 'owner'),
      StoreCustomer(
        storeId: 'musical',
        customerId: 'bondon',
        ownerId: 'owner',
        openingBalance: 5000,
      ),
    ]);

    await tester.tap(find.text('Collect').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Reduces the balance at Khan Musical'),
        findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '5000');
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();

    expect(service.created, hasLength(1));
    expect(service.created.single.storeId, 'musical');
    expect(service.created.single.type, TransactionType.payment);
  });

  testWidgets('an advance at one store does not hide a due at another',
      (tester) async {
    final balances = LedgerBalances(
      const [
        StoreCustomer(
            storeId: 'glass', customerId: 'bondon', openingBalance: 20000),
        StoreCustomer(storeId: 'musical', customerId: 'bondon'),
      ],
      [
        LedgerTransaction(
          id: 'advance',
          storeId: 'musical',
          customerId: 'bondon',
          type: TransactionType.payment,
          description: 'Advance',
          amount: 20000,
          date: DateTime(2026, 1, 1),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: CustomersPage(
          customers: const [_bondon],
          balances: balances,
          searchController: TextEditingController(),
          onOpenLedger: (_) {},
          onEdit: (_) {},
          onSetActive: (_, __) {},
          onAdd: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Settled'), findsNothing);
    expect(find.text('Due'), findsOneWidget);
    expect(find.textContaining('20,000'), findsWidgets);
    expect(find.textContaining('advance'), findsOneWidget);
  });
}
