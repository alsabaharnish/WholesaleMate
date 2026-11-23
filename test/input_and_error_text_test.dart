import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/formatting.dart';
import 'package:wholesalemate/services.dart';

TextEditingValue _type(TextInputFormatter formatter, String text) =>
    formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );

void main() {
  group('DigitInputFormatter', () {
    test('converts Bengali digits in amounts instead of dropping them', () {
      final value = _type(DigitInputFormatter.amount, '৫০০০.৫০');
      expect(value.text, '5000.50');
      expect(value.selection.baseOffset, value.text.length);
    });

    test('drops separators and letters from amounts', () {
      expect(_type(DigitInputFormatter.amount, '৳ 5,000').text, '5000');
    });

    test('keeps phone punctuation and converts Bengali digits', () {
      expect(
        _type(DigitInputFormatter.phone, '+৮৮০ ১৭০০-০০০০০০').text,
        '+880 1700-000000',
      );
    });

    test('keeps the cursor next to the character it followed', () {
      final value = DigitInputFormatter.amount.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '1,2|34',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(value.text, '1234');
      expect(value.selection.baseOffset, 2);
    });
  });

  group('friendlyWriteError', () {
    test('explains a rules refusal without backend wording', () {
      final message = friendlyWriteError(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'The caller does not have permission to execute the '
              'specified operation.',
        ),
        'Could not save the customer.',
      );
      expect(message, startsWith('Could not save the customer.'));
      expect(message, isNot(contains('caller')));
      expect(message, contains('controller'));
    });

    test('never shows exception text for app errors', () {
      final message = friendlyWriteError(
        ArgumentError.value('x', 'customer.id', 'internal detail'),
        'Could not save the customer.',
      );
      expect(message, 'Could not save the customer. Please try again.');
    });

    test('points offline failures at the connection', () {
      final message = friendlyWriteError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        'Could not send the store request.',
      );
      expect(message, contains('internet connection'));
    });
  });
}
