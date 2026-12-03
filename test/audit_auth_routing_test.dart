import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/main.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirestore extends Fake implements FirebaseFirestore {}

class _FakeUser extends Fake implements User {
  _FakeUser({this.emailVerified = true});

  @override
  String get uid => 'u1';

  @override
  final bool emailVerified;

  @override
  String? get email => 'owner@example.com';
}

class _FakeAuthService extends AuthService {
  _FakeAuthService(this.user) : super(auth: _FakeFirebaseAuth());

  final User? user;
  int signOuts = 0;

  @override
  Stream<User?> get authChanges => Stream<User?>.value(user);

  @override
  String get currentEmail => user?.email ?? '';

  @override
  Future<void> signOut() async => signOuts++;
}

/// An auth service whose signed-in user the test switches by hand.
class _SwitchableAuthService extends AuthService {
  _SwitchableAuthService() : super(auth: _FakeFirebaseAuth());

  final users = StreamController<User?>.broadcast();

  @override
  Stream<User?> get authChanges => users.stream;

  @override
  String get currentEmail => '';
}

/// Hands out a new profile stream on every subscription request, so a test
/// can tell a retry from the original listener.
class _FakeProfileService extends ProfileService {
  _FakeProfileService() : super(firestore: _FakeFirestore());

  final List<StreamController<AppUserProfile?>> streams = [];

  @override
  Stream<AppUserProfile?> watchProfile(String uid) {
    final controller = StreamController<AppUserProfile?>();
    streams.add(controller);
    return controller.stream;
  }
}

/// Verification always succeeds and finds no invitation.
class _FakeRegistrationService extends RegistrationService {
  _FakeRegistrationService()
      : super(auth: _FakeFirebaseAuth(), firestore: _FakeFirestore());

  (String, String, String)? details;

  @override
  Future<RegistrationStep> completeRegistration() async =>
      RegistrationStep.needsBusinessDetails;

  @override
  Future<void> completeSelfRegistration({
    required String businessName,
    required String ownerName,
    required String phone,
  }) async =>
      details = (businessName, ownerName, phone);
}

AppUserProfile _wholesaler({
  String status = 'active',
  bool active = true,
  String businessId = 'u1',
}) =>
    AppUserProfile(
      uid: 'u1',
      email: 'owner@example.com',
      displayName: 'Owner',
      role: AccountRole.wholesaler,
      active: active,
      status: status,
      businessId: businessId,
    );

Future<_FakeProfileService> _pumpGate(
  WidgetTester tester,
  _FakeAuthService auth,
) async {
  final profiles = _FakeProfileService();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    home: AuthGate(
      authService: auth,
      profileService: profiles,
      registrationService: RegistrationService(
        auth: _FakeFirebaseAuth(),
        firestore: _FakeFirestore(),
      ),
    ),
  ));
  await tester.pump();
  return profiles;
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  testWidgets(
      'a wholesaler whose business is not their own account is not '
      'sent into a workspace the rules refuse', (tester) async {
    final profiles = await _pumpGate(tester, _FakeAuthService(_FakeUser()));
    profiles.streams.single.add(_wholesaler(businessId: 'someone-else'));
    await tester.pump();
    await tester.pump();

    expect(find.text(l10n.authIncompleteTitle), findsOneWidget);
  });

  testWidgets(
      'an active flag with a status other than "active" is treated as '
      'paused access', (tester) async {
    final profiles = await _pumpGate(tester, _FakeAuthService(_FakeUser()));
    profiles.streams.single.add(_wholesaler(status: 'disabled'));
    await tester.pump();
    await tester.pump();

    expect(find.text(l10n.authSuspendedTitle), findsOneWidget);
  });

  testWidgets('an unverified wholesaler is held at email verification',
      (tester) async {
    final profiles = await _pumpGate(
      tester,
      _FakeAuthService(_FakeUser(emailVerified: false)),
    );
    profiles.streams.single.add(_wholesaler());
    await tester.pump();
    await tester.pump();

    expect(find.text(l10n.authVerifyTitle), findsOneWidget);
  });

  testWidgets(
      'a profile that never arrives offers a way out instead of an '
      'endless splash', (tester) async {
    final auth = _FakeAuthService(_FakeUser());
    await _pumpGate(tester, auth);
    expect(find.text(l10n.authPreparingWorkspace), findsOneWidget);
    expect(find.text(l10n.commonSignOut), findsNothing);

    await tester.pump(const Duration(seconds: 13));
    expect(find.text(l10n.auditAuthStillConnecting), findsOneWidget);

    await tester.tap(find.text(l10n.commonSignOut));
    await tester.pump();
    expect(auth.signOuts, 1);
  });

  testWidgets('a failed profile read can be retried without signing out',
      (tester) async {
    final profiles = await _pumpGate(tester, _FakeAuthService(_FakeUser()));
    profiles.streams.single.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.authProfileErrorTitle), findsOneWidget);

    await tester.tap(find.text(l10n.commonTryAgain));
    await tester.pump();
    expect(profiles.streams, hasLength(2));

    profiles.streams.last.add(_wholesaler(status: 'pending', active: false));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.authPendingTitle), findsOneWidget);
  });

  testWidgets(
      'a verified sign-up with no invitation is asked for its business, '
      'which opens the account', (tester) async {
    final registration = _FakeRegistrationService();
    final profiles = _FakeProfileService();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: AuthGate(
        authService: _FakeAuthService(_FakeUser()),
        profileService: profiles,
        registrationService: registration,
      ),
    ));
    await tester.pump();
    profiles.streams.single.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.authVerifyTitle), findsOneWidget);

    await tester.tap(find.text(l10n.authVerifiedFinishRegistration));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.authBusinessDetailsTitle), findsOneWidget);

    // Nothing is sent until every field is valid.
    await tester.ensureVisible(find.text(l10n.authCreateWorkspace));
    await tester.tap(find.text(l10n.authCreateWorkspace));
    await tester.pump();
    expect(find.text(l10n.authEnterBusinessName), findsOneWidget);
    expect(registration.details, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.authBusinessName),
      'Khan Trade',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.authYourName),
      'Rahim Khan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.authBusinessPhone),
      '01712345678',
    );
    await tester.ensureVisible(find.text(l10n.authCreateWorkspace));
    await tester.tap(find.text(l10n.authCreateWorkspace));
    await tester.pump();
    expect(registration.details, ('Khan Trade', 'Rahim Khan', '01712345678'));
  });

  testWidgets('screens opened before any workspace close on sign-out',
      (tester) async {
    final auth = _SwitchableAuthService();
    addTearDown(auth.users.close);
    final routes = WorkspaceRoutes();
    final profiles = _FakeProfileService();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      navigatorObservers: [routes],
      home: AuthGate(
        authService: auth,
        profileService: profiles,
        registrationService: RegistrationService(
          auth: _FakeFirebaseAuth(),
          firestore: _FakeFirestore(),
        ),
        workspaceRoutes: routes,
      ),
    ));
    auth.users.add(_FakeUser());
    await tester.pump();
    profiles.streams.single.add(_wholesaler(status: 'pending', active: false));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.authPendingTitle), findsOneWidget);

    // A pending wholesaler opens a page that carries their account, such as
    // account deletion with their email filled in.
    unawaited(tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Deletion request')),
          ),
        ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Deletion request'), findsOneWidget);

    auth.users.add(null);
    // The sign-out reaches the gate, the close is scheduled after that
    // frame, and the removal is drawn on the next one.
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(l10n.authPendingTitle), findsNothing);
    expect(find.text('Deletion request'), findsNothing,
        reason: 'the next person to sign in must not see it');
  });
}
