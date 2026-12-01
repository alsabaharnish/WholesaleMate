import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/accounting_calculator.dart';
import 'package:wholesalemate/theme.dart';

void _enter(AccountingCalculator calculator, String text) {
  for (final char in text.split('')) {
    char == '.' ? calculator.inputDecimal() : calculator.inputDigit(char);
  }
}

void main() {
  group('copying the calculator amount', () {
    test('copies plain digits that an amount box accepts', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '1050.3');
      calculator.chooseOperation(CalculatorOperation.subtract);
      _enter(calculator, '1000.1');
      calculator.calculate();
      expect(calculator.copyText, '50.2');

      calculator.clear();
      _enter(calculator, '1234567');
      expect(calculator.copyText, '1234567');
    });

    test('drops a trailing point and writes large results out in full', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '12.');
      expect(calculator.copyText, '12');

      calculator.clear();
      _enter(calculator, '999999999999999');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '1');
      calculator.calculate();
      expect(calculator.rawEntry, contains('e'));
      expect(calculator.copyText, '1000000000000000');
    });

    test('offers nothing to copy while an error is showing', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '5');
      calculator.chooseOperation(CalculatorOperation.divide);
      _enter(calculator, '0');
      calculator.calculate();
      expect(calculator.hasError, isTrue);
      expect(calculator.copyText, isNull);
    });
  });

  testWidgets('the copy button puts the amount on the clipboard',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: AccountingCalculatorPage()),
    ));
    await tester.tap(find.text('1'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pump();

    await tester.tap(find.byTooltip('Copy result'));
    await tester.pump();
    expect(copied, '1250');
    expect(find.textContaining('Copied ৳1,250'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the copy button is hidden while an error shows', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calculator = AccountingCalculator();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: AccountingCalculatorPage(calculator: calculator)),
    ));
    expect(find.byTooltip('Copy result'), findsOneWidget);

    await tester.tap(find.text('5'));
    await tester.tap(find.text('÷'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('='));
    await tester.pump();
    expect(calculator.hasError, isTrue);
    expect(find.byTooltip('Copy result'), findsNothing);
  });
}
