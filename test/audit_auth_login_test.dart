import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/l10n/l10n.dart';
import 'package:wholesalemate/login_screen.dart';
import 'package:wholesalemate/main.dart' show appLocalizationsDelegates;
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirestore extends Fake implements FirebaseFirestore {}

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(auth: _FakeFirebaseAuth());

  final List<String> resets = [];
  Completer<void> reset = Completer<void>();

  @override
  Future<void> sendPasswordReset(String email) {
    resets.add(email);
    return reset.future;
  }
}

Future<_FakeAuthService> _pumpLogin(WidgetTester tester) async {
  final auth = _FakeAuthService();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    home: LoginScreen(
      authService: auth,
      registrationService: InvitationRegistrationService(
        auth: _FakeFirebaseAuth(),
        firestore: _FakeFirestore(),
      ),
    ),
  ));
  await tester.pump();
  return auth;
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  testWidgets(
      'the keyboard cannot autocorrect the login name or a shown '
      'password', (tester) async {
    await _pumpLogin(tester);
    final fields = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(fields, hasLength(2));
    for (final field in fields) {
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
    }

    // Still true once the password is shown.
    await tester.tap(find.byTooltip(l10n.authShowPassword));
    await tester.pump();
    final password =
        tester.widgetList<EditableText>(find.byType(EditableText)).last;
    expect(password.obscureText, isFalse);
    expect(password.autocorrect, isFalse);
  });

  testWidgets('a password reset on its way cannot be requested twice',
      (tester) async {
    final auth = await _pumpLogin(tester);

    await tester.tap(find.text(l10n.authForgotPassword));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'owner@example.com',
    );
    await tester.tap(find.text(l10n.authSendResetEmail));
    await tester.pumpAndSettle();

    expect(auth.resets, ['owner@example.com']);
    expect(find.text(l10n.auditAuthSendingReset), findsOneWidget);
    // The link is disabled, so tapping it opens no second dialog.
    await tester.tap(find.text(l10n.auditAuthSendingReset));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    auth.reset.complete();
    await tester.pumpAndSettle();
    expect(find.text(l10n.authForgotPassword), findsOneWidget);
    expect(find.text(l10n.authResetSent('owner@example.com')), findsOneWidget);
    expect(auth.resets, hasLength(1));
  });
}
