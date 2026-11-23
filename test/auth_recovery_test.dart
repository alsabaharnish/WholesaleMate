import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/main.dart';
import 'package:wholesalemate/services.dart';
import 'package:wholesalemate/theme.dart';

class _TestFirestore extends Fake implements FirebaseFirestore {}

class _TestUser extends Fake implements User {
  bool deleted = false;
  bool failVerification = true;
  int messages = 0;

  @override
  bool get emailVerified => false;

  @override
  Future<void> reload() async {}

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    messages++;
    if (failVerification) {
      throw FirebaseAuthException(
        code: 'network-request-failed',
        message: 'Internal provider diagnostics',
      );
    }
  }

  @override
  Future<void> delete() async {
    deleted = true;
  }
}

class _TestCredential extends Fake implements UserCredential {
  _TestCredential(this.user);

  @override
  final User user;
}

class _TestAuth extends Fake implements FirebaseAuth {
  _TestAuth(this.user);

  final _TestUser user;
  FirebaseAuthException? resetError;

  @override
  User get currentUser => user;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async =>
      _TestCredential(user);

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    final error = resetError;
    if (error != null) throw error;
  }
}

void main() {
  test('failed verification email keeps the created account for resend',
      () async {
    final user = _TestUser();
    final auth = _TestAuth(user);
    final registration = InvitationRegistrationService(
      auth: auth,
      firestore: _TestFirestore(),
    );

    await expectLater(
      registration.register(
          email: 'owner@example.com', password: 'Password123!'),
      throwsA(isA<RegistrationFailure>().having(
        (error) => error.message,
        'message',
        contains('Your account was created'),
      )),
    );
    expect(user.deleted, isFalse);
    expect(auth.currentUser, same(user));

    user.failVerification = false;
    await registration.resendEmailVerification();
    expect(user.messages, 2);
  });

  test('password reset does not disclose an unknown email account', () async {
    final auth = _TestAuth(_TestUser())
      ..resetError = FirebaseAuthException(code: 'user-not-found');

    await AuthService(auth: auth).sendPasswordReset('unknown@example.com');
  });

  test('unknown auth errors do not display raw provider diagnostics', () {
    final message = authenticationErrorMessage(
      FirebaseAuthException(
        code: 'unexpected-provider-error',
        message: 'Internal provider diagnostics',
      ),
      fallback: 'Please try signing in again.',
    );
    expect(message, 'Please try signing in again.');
  });

  testWidgets('startup recovery remains usable after a failed retry',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: StartupFailureScreen(onRetry: () async {
        retries++;
        throw StateError('Internal provider diagnostics');
      }),
    ));

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(retries, 1);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('Internal provider diagnostics'), findsNothing);
    expect(find.textContaining('flutterfire'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
