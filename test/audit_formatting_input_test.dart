import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/models.dart';
import 'package:wholesalemate/services.dart';

void main() {
  test('formatAmountForInput never fills a field with more than 2 decimals',
      () {
    expect(formatAmountForInput(5000.0), '5000');
    expect(formatAmountForInput(100.5), '100.5');
    expect(formatAmountForInput(10.10), '10.1');
    expect(formatAmountForInput(0.1 + 0.2), '0.3');
    expect(formatAmountForInput(1234.567), '1234.57');
    expect(formatAmountForInput(-250.0), '-250');
    expect(formatAmountForInput(0), '');
    expect(formatAmountForInput(0.001), '');
    expect(formatAmountForInput(double.nan), '');
    expect(formatAmountForInput(1e15), '1000000000000000');
  });

  test('a business phone saved with Bangla digits can be searched', () {
    const account = BusinessAccount(
      id: 'b1',
      businessName: 'Khan Trade',
      ownerName: 'Karim',
      email: 'khan@example.com',
      phone: '০১৭১২৩৪৫৬৭৮',
      status: BusinessStatus.active,
    );
    expect(account.matches('01712'), isTrue);
  });

  test('newer Firebase sign-in codes get a specific message', () {
    String message(String code) => authenticationErrorMessage(
          FirebaseAuthException(code: code),
          fallback: 'fallback',
        );
    expect(message('invalid-login-credentials'), isNot('fallback'));
    expect(message('invalid-login-credentials'), message('wrong-password'));
    expect(message('quota-exceeded'), message('too-many-requests'));
  });
}
