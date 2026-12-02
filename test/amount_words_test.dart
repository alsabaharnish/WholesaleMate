import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/amount_words.dart';
import 'package:wholesalemate/l10n/l10n.dart';

void main() {
  group('amount in words, English', () {
    String words(num value) => amountInWords(value, bangla: false);

    test('small amounts and the teens', () {
      expect(words(0), 'Zero taka only');
      expect(words(1), 'One taka only');
      expect(words(13), 'Thirteen taka only');
      expect(words(20), 'Twenty taka only');
      expect(words(99), 'Ninety-nine taka only');
    });

    test('hundreds and thousands', () {
      expect(words(100), 'One hundred taka only');
      expect(words(101), 'One hundred one taka only');
      expect(words(999), 'Nine hundred ninety-nine taka only');
      expect(words(1000), 'One thousand taka only');
      expect(words(10940), 'Ten thousand nine hundred forty taka only');
      expect(
        words(99999),
        'Ninety-nine thousand nine hundred ninety-nine taka only',
      );
    });

    test('groups by lakh and crore, not million', () {
      expect(words(100000), 'One lakh taka only');
      expect(words(125000), 'One lakh twenty-five thousand taka only');
      expect(
        words(1234567),
        'Twelve lakh thirty-four thousand five hundred sixty-seven taka only',
      );
      expect(words(10000000), 'One crore taka only');
      // The largest single entry the ledger accepts.
      expect(words(100000000), 'Ten crore taka only');
    });

    test('a summed balance above 99 crore counts crore again', () {
      expect(words(1020000000), 'One hundred two crore taka only');
      expect(
        words(12345678901),
        'One thousand two hundred thirty-four crore fifty-six lakh '
        'seventy-eight thousand nine hundred one taka only',
      );
    });

    test('poisha', () {
      expect(words(12.5), 'Twelve taka and fifty poisha only');
      expect(words(0.05), 'Five poisha only');
      expect(words(1500.75),
          'One thousand five hundred taka and seventy-five poisha only');
    });

    test('rounds to the poisha and survives floating-point noise', () {
      // 0.1 + 0.2 is 0.30000000000000004 as a double.
      expect(words(0.1 + 0.2), 'Thirty poisha only');
      expect(words(1.01), 'One taka and one poisha only');
      expect(words(19.999), 'Twenty taka only');
    });

    test('the sign is ignored and non-finite values give nothing', () {
      expect(words(-250), 'Two hundred fifty taka only');
      expect(words(double.nan), '');
      expect(words(double.infinity), '');
    });
  });

  group('amount in words, Bangla', () {
    String words(num value) => amountInWords(value, bangla: true);

    test('every number below one hundred has its own word', () {
      expect(words(0), 'শূন্য টাকা মাত্র');
      expect(words(1), 'এক টাকা মাত্র');
      expect(words(19), 'উনিশ টাকা মাত্র');
      expect(words(25), 'পঁচিশ টাকা মাত্র');
      expect(words(47), 'সাতচল্লিশ টাকা মাত্র');
      expect(words(79), 'উনআশি টাকা মাত্র');
      expect(words(99), 'নিরানব্বই টাকা মাত্র');
    });

    test('the table holds one distinct word for each of 0–99', () {
      final seen = <String>{};
      for (var n = 0; n < 100; n++) {
        final text = words(n);
        expect(text, endsWith(' টাকা মাত্র'), reason: '$n');
        expect(seen.add(text), isTrue, reason: '$n repeats another number');
      }
    });

    test('hundreds join the digit: একশত, পাঁচশত', () {
      expect(words(100), 'একশত টাকা মাত্র');
      expect(words(550), 'পাঁচশত পঞ্চাশ টাকা মাত্র');
      expect(words(905), 'নয়শত পাঁচ টাকা মাত্র');
    });

    test('thousand, lakh and crore', () {
      expect(words(10940), 'দশ হাজার নয়শত চল্লিশ টাকা মাত্র');
      expect(words(125000), 'এক লক্ষ পঁচিশ হাজার টাকা মাত্র');
      expect(
        words(1234567),
        'বারো লক্ষ চৌত্রিশ হাজার পাঁচশত সাতষট্টি টাকা মাত্র',
      );
      expect(words(100000000), 'দশ কোটি টাকা মাত্র');
      expect(words(1020000000), 'একশত দুই কোটি টাকা মাত্র');
    });

    test('poisha', () {
      expect(words(12.5), 'বারো টাকা পঞ্চাশ পয়সা মাত্র');
      expect(words(0.05), 'পাঁচ পয়সা মাত্র');
    });
  });

  group('follows the app language by default', () {
    tearDown(() => L10n.use(const Locale('en')));

    test('English then Bangla', () {
      L10n.use(const Locale('en'));
      expect(amountInWords(5000), 'Five thousand taka only');
      L10n.use(const Locale('bn'));
      expect(amountInWords(5000), 'পাঁচ হাজার টাকা মাত্র');
    });
  });
}
