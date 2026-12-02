import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/dialogs.dart';
import 'package:wholesalemate/home_screen.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _UnusedAuth extends Fake implements FirebaseAuth {}

class _UnusedFirestore extends Fake implements FirebaseFirestore {}

final _today = DateUtils.dateOnly(DateTime.now());

/// One store. Bondon promised to pay yesterday; Rahman has a credit limit.
class _TermsService extends FirestoreService {
  _TermsService() : super(ownerId: 'owner', firestore: _UnusedFirestore());

  final savedTerms = <StoreCustomer>[];

  @override
  Stream<BusinessAccount?> watchBusiness() => Stream.value(null);
  @override
  Stream<List<Customer>> watchCustomers() =>
      Stream.value(const [_bondon, _rahman]);
  @override
  Stream<List<LedgerTransaction>> watchTransactions() => Stream.value(const []);
  @override
  Stream<List<Store>> watchStores() => Stream.value(const [_glass]);
  @override
  Stream<List<StoreRequest>> watchStoreRequests() => Stream.value(const []);
  @override
  Stream<List<StoreCustomer>> watchStoreCustomers() => Stream.value([
        StoreCustomer(
          storeId: 'glass',
          customerId: 'bondon',
          ownerId: 'owner',
          openingBalance: 5000,
          promiseDate: _today.subtract(const Duration(days: 1)),
        ),
        const StoreCustomer(
          storeId: 'glass',
          customerId: 'rahman',
          ownerId: 'owner',
          openingBalance: 1000,
          creditLimit: 1500,
        ),
      ]);

  @override
  Future<WriteOutcome> updateAccountTerms(StoreCustomer account) async {
    savedTerms.add(account);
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
const _bondon = Customer(
  id: 'bondon',
  ownerId: 'owner',
  shopName: 'Bondon Store',
  ownerName: 'Md Bondon',
  location: 'Dhaka',
  phone: '01700000000',
);
const _rahman = Customer(
  id: 'rahman',
  ownerId: 'owner',
  shopName: 'Rahman Traders',
  ownerName: 'Md Rahman',
  location: 'Khulna',
  phone: '01800000000',
);
const _profile = AppUserProfile(
  uid: 'owner',
  email: 'owner@example.com',
  displayName: 'Owner',
  role: AccountRole.wholesaler,
  active: true,
  businessId: 'owner',
);

Future<_TermsService> _pumpHome(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1600);
  addTearDown(tester.view.reset);
  final service = _TermsService();
  addTearDown(service.dispose);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: HomeScreen(
      profile: _profile,
      authService: AuthService(auth: _UnusedAuth()),
      firestoreService: service,
    ),
  ));
  await tester.pumpAndSettle();
  return service;
}

void main() {
  testWidgets(
      'from the dashboard card to the promised dues, and a new promised '
      'date saved from the ledger', (tester) async {
    final service = await _pumpHome(tester);

    expect(
      find.text('1 customer promised to pay by today · ৳5,000'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('promises-due-card')));
    await tester.pumpAndSettle();

    // The dues list opens already narrowed to the promise that came due.
    expect(find.text('Promised by today (1)'), findsOneWidget);
    expect(find.text('Promised date passed yesterday'), findsOneWidget);
    expect(find.text('Rahman Traders'), findsNothing);

    await tester.tap(find.text('Bondon Store'));
    await tester.pumpAndSettle();
    expect(find.byType(LedgerDialog), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountTermsDialog), findsOneWidget);

    await tester.tap(find.text('In 7 days'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = service.savedTerms.single;
    expect(saved.id, 'glass_bondon');
    expect(
        saved.promiseDate, DateTime(_today.year, _today.month, _today.day + 7));
    expect(saved.creditLimit, 0);
    // The rest of the account travels with it untouched.
    expect(saved.openingBalance, 5000);
    expect(find.text('Limit and promised date saved.'), findsOneWidget);
  });

  testWidgets('a sale recorded from the ledger is checked against the limit',
      (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahman Traders').first);
    await tester.pumpAndSettle();
    expect(find.text('Limit ৳1,500'), findsOneWidget);

    await tester.tap(find.text('Add sale'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount *'),
      '600',
    );
    await tester.pump();
    expect(
      find.text(
        'This sale takes the due to ৳1,600, above the ৳1,500 credit limit.',
      ),
      findsOneWidget,
    );
    expect(find.text('Six hundred taka only'), findsOneWidget);
  });

  testWidgets('switching the promised filter off shows everyone again',
      (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.byKey(const ValueKey('promises-due-card')));
    await tester.pumpAndSettle();
    expect(find.text('Rahman Traders'), findsNothing);

    await tester.tap(find.text('Promised by today (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Rahman Traders'), findsOneWidget);
    expect(find.text('Bondon Store'), findsOneWidget);
  });
}
