import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/controller_dashboard.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/main.dart' show appLocalizationsDelegates;
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirestore extends Fake implements FirebaseFirestore {}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(auth: _FakeFirebaseAuth());
}

/// Every `watch…` call returns a fresh stream, as Firestore does, so a retry
/// can be told apart from the first listener.
class _FakeControllerService extends SystemControllerService {
  _FakeControllerService()
      : super(firestore: _FakeFirestore(), auth: _FakeFirebaseAuth());

  final businesses = <StreamController<List<BusinessAccount>>>[];
  final requests = <StreamController<List<StoreRequest>>>[];
  final stores = <StreamController<List<Store>>>[];

  final approved = <StoreRequest>[];
  final rejected = <String>[];
  final invites = <String>[];
  Completer<void> approval = Completer<void>();
  ControllerFailure? inviteFailure;

  StreamController<T> _add<T>(List<StreamController<T>> into) {
    final controller = StreamController<T>();
    into.add(controller);
    return controller;
  }

  @override
  Stream<List<BusinessAccount>> watchBusinesses() => _add(businesses).stream;

  @override
  Stream<List<WholesalerInvite>> watchInvites() =>
      Stream.value(const <WholesalerInvite>[]);

  @override
  Stream<List<Customer>> watchAllCustomers() =>
      Stream.value(const <Customer>[]);

  @override
  Stream<List<LedgerTransaction>> watchAllTransactions() =>
      Stream.value(const <LedgerTransaction>[]);

  @override
  Stream<List<Store>> watchAllStores() => _add(stores).stream;

  @override
  Stream<List<StoreCustomer>> watchAllStoreCustomers() =>
      Stream.value(const <StoreCustomer>[]);

  @override
  Stream<List<StoreRequest>> watchAllStoreRequests() => _add(requests).stream;

  @override
  Future<void> approveStoreRequest(StoreRequest request) {
    approved.add(request);
    if (!request.isPending) {
      return Future.error(const ControllerFailure('Already reviewed.'));
    }
    return approval.future;
  }

  @override
  Future<void> rejectStoreRequest(
    StoreRequest request, {
    String reason = '',
  }) async {
    rejected.add(reason);
  }

  @override
  Future<void> createWholesalerInvite({
    required String businessName,
    required String ownerName,
    required String email,
    required String phone,
  }) async {
    invites.add(email);
    final failure = inviteFailure;
    if (failure != null) throw failure;
  }
}

const _controller = AppUserProfile(
  uid: 'c1',
  email: 'controller@example.com',
  displayName: 'Controller',
  role: AccountRole.controller,
  active: true,
);

const _khan = BusinessAccount(
  id: 'w1',
  businessName: 'Khan Trade',
  ownerName: 'Rahim Khan',
  email: 'khan@example.com',
  phone: '01711000000',
  status: BusinessStatus.active,
);

const _bondhu = BusinessAccount(
  id: 'w2',
  businessName: 'Bondhu Traders',
  ownerName: 'Karim',
  email: 'bondhu@example.com',
  phone: '01811000000',
  status: BusinessStatus.active,
);

StoreRequest _request(StoreRequestStatus status) => StoreRequest(
      id: 'r1',
      ownerId: 'w1',
      storeName: 'Khan Glass',
      ownerName: 'Rahim Khan',
      location: 'Dhaka',
      phone: '01711000000',
      status: status,
    );

Future<_FakeControllerService> _pumpDashboard(
  WidgetTester tester, {
  List<BusinessAccount> businesses = const [_khan],
  List<Store> stores = const [],
  List<StoreRequest> requests = const [],
  double textScale = 1,
  Size size = const Size(900, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final service = _FakeControllerService();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: ControllerDashboard(
      profile: _controller,
      authService: _FakeAuthService(),
      controllerService: service,
    ),
  ));
  service.businesses.last.add(businesses);
  service.stores.last.add(stores);
  service.requests.last.add(requests);
  await tester.pump();
  await tester.pump();
  return service;
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  testWidgets('an approval on its way cannot be sent twice', (tester) async {
    final service = await _pumpDashboard(
      tester,
      requests: [_request(StoreRequestStatus.pending)],
    );

    await tester
        .tap(find.widgetWithText(FilledButton, l10n.controllerApproveStore));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(l10n.controllerApproveStore),
    ));
    // A spinner turns while the approval is on its way, so the dialog's exit
    // is waited out by time rather than by settling.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(service.approved, hasLength(1));

    // The card's buttons wait for the first approval.
    await tester.tap(
      find.widgetWithText(FilledButton, l10n.controllerApproveStore),
      warnIfMissed: false,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AlertDialog), findsNothing);
    expect(service.approved, hasLength(1));

    service.approval.complete();
    await tester.pumpAndSettle();
    expect(find.text(l10n.controllerStoreOpened('Khan Glass')), findsOneWidget);
  });

  testWidgets(
      'a request reviewed elsewhere while the dialog was open is not '
      'approved from the stale copy', (tester) async {
    final service = await _pumpDashboard(
      tester,
      requests: [_request(StoreRequestStatus.pending)],
    );

    await tester
        .tap(find.widgetWithText(FilledButton, l10n.controllerApproveStore));
    await tester.pumpAndSettle();
    // Another controller rejects it meanwhile.
    service.requests.last.add([_request(StoreRequestStatus.rejected)]);
    await tester.pump();
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(l10n.controllerApproveStore),
    ));
    await tester.pumpAndSettle();

    expect(service.approved.single.isPending, isFalse);
    expect(find.text('Already reviewed.'), findsOneWidget);
  });

  testWidgets(
      'a rejection reason too long for the server keeps the dialog '
      'open with the typing intact', (tester) async {
    final service = await _pumpDashboard(
      tester,
      requests: [_request(StoreRequestStatus.pending)],
    );

    await tester.tap(find.text(l10n.controllerReject));
    await tester.pumpAndSettle();
    // 300 letters, but 600 characters to the server: "ক্ষ" is one letter.
    final reason = 'ক্ষ' * 200;
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      reason,
    );
    await tester.tap(find.text(l10n.controllerRejectRequest));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text(l10n.controllerFieldTooLong(l10n.controllerReasonLabel, 500)),
      findsOneWidget,
    );
    expect(service.rejected, isEmpty);
  });

  testWidgets('a refused invitation keeps the dialog and what was typed',
      (tester) async {
    final service = await _pumpDashboard(tester);
    service.inviteFailure = const ControllerFailure('Invitation exists.');

    await tester.tap(find.text(l10n.controllerInviteWholesaler).first);
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'Khan Glass House');
    await tester.enterText(fields.at(1), 'Rahim Khan');
    await tester.enterText(fields.at(2), 'Glass@Example.com ');
    await tester.enterText(fields.at(3), '01711000000');
    await tester.tap(find.text(l10n.controllerCreateInvite));
    await tester.pumpAndSettle();

    expect(service.invites, ['glass@example.com']);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Invitation exists.'), findsOneWidget);
    expect(find.text('Khan Glass House'), findsOneWidget);
  });

  testWidgets(
      'the search stays on screen and applied after the list is '
      'reloaded', (tester) async {
    final service = await _pumpDashboard(
      tester,
      businesses: const [_khan, _bondhu],
    );
    await tester.enterText(find.byType(TextField).first, 'khan');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Bondhu Traders'), findsNothing);

    service.businesses.last.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    await tester.pump();
    await tester.tap(find.text(l10n.commonTryAgain));
    await tester.pump();
    service.businesses.last.add(const [_khan, _bondhu]);
    service.stores.last.add(const []);
    await tester.pump();
    await tester.pump();

    expect(find.text('Khan Trade'), findsOneWidget);
    expect(find.text('Bondhu Traders'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'khan',
    );
  });

  testWidgets('a failed approval queue is reported, not hidden',
      (tester) async {
    final service = await _pumpDashboard(tester);
    service.requests.last.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.auditAuthRequestsUnavailable), findsOneWidget);

    await tester.tap(find.text(l10n.commonTryAgain));
    await tester.pump();
    service.requests.last.add([_request(StoreRequestStatus.pending)]);
    await tester.pump();
    expect(find.text(l10n.auditAuthRequestsUnavailable), findsNothing);
    expect(find.text('Khan Glass'), findsOneWidget);
  });

  testWidgets('store rows fit a 320dp phone with large text', (tester) async {
    await _pumpDashboard(
      tester,
      textScale: 2,
      size: const Size(320, 900),
      stores: const [
        Store(
          id: 's1',
          ownerId: 'w1',
          storeName: 'Khan Glass and Mirror Wholesale',
          ownerName: 'Rahim',
          location: 'Dhaka',
          phone: '01711000000',
          status: StoreStatus.active,
        ),
        Store(
          id: 's2',
          ownerId: 'w1',
          storeName: 'Khan Musical Instruments',
          ownerName: 'Rahim',
          location: 'Dhaka',
          phone: '01711000000',
          status: StoreStatus.suspended,
        ),
      ],
    );
    await tester.scrollUntilVisible(
      find.text(l10n.controllerReactivate),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
