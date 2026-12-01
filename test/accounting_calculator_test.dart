import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wholesalemate/accounting_calculator.dart';
import 'package:wholesalemate/theme.dart';

void _enter(AccountingCalculator calculator, String value) {
  for (final character in value.characters) {
    if (character == '.') {
      calculator.inputDecimal();
    } else {
      calculator.inputDigit(character);
    }
  }
}

void main() {
  group('AccountingCalculator input', () {
    test('accepts decimals and preserves accounting-friendly input formatting',
        () {
      final calculator = AccountingCalculator();

      _enter(calculator, '12345.60');

      expect(calculator.rawEntry, '12345.60');
      expect(calculator.value, 12345.6);
      expect(calculator.displayText, '৳12,345.60');

      calculator.backspace();
      expect(calculator.rawEntry, '12345.6');
      expect(calculator.displayText, '৳12,345.6');
    });

    test('ignores a second decimal point and caps the number of input digits',
        () {
      final calculator = AccountingCalculator();

      _enter(calculator, '1.2');
      calculator.inputDecimal();
      _enter(calculator, '34567890123456789');

      expect('.'.allMatches(calculator.rawEntry), hasLength(1));
      expect(
        calculator.rawEntry.replaceAll(RegExp(r'\D'), ''),
        hasLength(AccountingCalculator.maxInputDigits),
      );
    });

    test('toggles sign and clears a one-character entry with backspace', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '12');
      calculator.toggleSign();
      expect(calculator.value, -12);
      expect(calculator.displayText, '৳−12');

      calculator.clear();
      calculator.inputDigit('7');
      calculator.backspace();
      expect(calculator.rawEntry, '0');
    });

    test('does not edit exponent digits as if they were amount digits', () {
      final calculator = AccountingCalculator();
      calculator.useHistoryResult(const CalculatorHistoryEntry(
        expression: 'Small result',
        result: 1e-14,
      ));
      calculator.backspace();
      expect(calculator.value, 0);

      calculator.useHistoryResult(const CalculatorHistoryEntry(
        expression: 'Small result',
        result: 1e-14,
      ));
      calculator.toggleSign();
      calculator.inputDigit('7');
      expect(calculator.value, 7);
    });

    test('rejects non-digit input through the digit API', () {
      final calculator = AccountingCalculator();

      expect(() => calculator.inputDigit('12'), throwsArgumentError);
      expect(() => calculator.inputDigit('x'), throwsArgumentError);
    });
  });

  group('AccountingCalculator operations', () {
    test('preserves every accepted digit when multiplying a large amount', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '123456789012345');
      calculator.chooseOperation(CalculatorOperation.multiply);
      calculator.inputDigit('1');
      calculator.calculate();

      expect(calculator.value, 123456789012345);
      expect(calculator.history.single.result, 123456789012345);
    });

    test('keeps small nonzero calculation results', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '0.0000001');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '0.0000001');
      calculator.calculate();

      expect(calculator.value, closeTo(1e-14, 1e-28));
      expect(calculator.value, greaterThan(0));
    });

    test('keeps significant digits when a result uses scientific notation', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '123456789012345');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '10');
      calculator.calculate();

      expect(calculator.value, 1234567890123450);
    });

    test('adds decimal amounts and records the result', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '125.5');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '24.5');
      calculator.calculate();

      expect(calculator.value, 150);
      expect(calculator.displayText, '৳150');
      expect(calculator.history, hasLength(1));
      expect(calculator.history.first.expression, '125.5 + 24.5');
      expect(calculator.history.first.result, 150);
    });

    test('evaluates chained operations from left to right', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '10');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '5');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '2');
      calculator.calculate();

      expect(calculator.value, 30);
      expect(calculator.history, hasLength(2));
      expect(calculator.history.first.expression, '15 × 2');
      expect(calculator.history.last.expression, '10 + 5');
    });

    test('allows the pending operator to be changed', () {
      final calculator = AccountingCalculator();

      calculator.inputDigit('8');
      calculator.chooseOperation(CalculatorOperation.add);
      calculator.chooseOperation(CalculatorOperation.divide);
      calculator.inputDigit('2');
      calculator.calculate();

      expect(calculator.value, 4);
      expect(calculator.history.single.expression, '8 ÷ 2');
    });

    test('uses contextual percentages for addition and multiplication', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '200');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '10');
      calculator.applyPercent();
      calculator.calculate();
      expect(calculator.value, 220, reason: '200 plus 10 percent');

      calculator.clear();
      _enter(calculator, '200');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '10');
      calculator.applyPercent();
      calculator.calculate();
      expect(calculator.value, 20, reason: '200 multiplied by 10 percent');
    });

    test('applies a negative operand', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '20');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '12');
      calculator.toggleSign();
      calculator.calculate();

      expect(calculator.value, 8);
    });

    test('handles divide by zero safely and recovers on the next digit', () {
      final calculator = AccountingCalculator();

      _enter(calculator, '10');
      calculator.chooseOperation(CalculatorOperation.divide);
      calculator.inputDigit('0');
      calculator.calculate();

      expect(calculator.hasError, isTrue);
      expect(calculator.displayText, 'Cannot divide by zero');
      expect(calculator.history, isEmpty);

      calculator.inputDigit('7');
      expect(calculator.hasError, isFalse);
      expect(calculator.value, 7);
      expect(calculator.displayText, '৳7');
    });

    test('starts a fresh amount when a digit follows a completed result', () {
      final calculator = AccountingCalculator();

      calculator.inputDigit('2');
      calculator.chooseOperation(CalculatorOperation.add);
      calculator.inputDigit('3');
      calculator.calculate();
      calculator.inputDigit('9');

      expect(calculator.value, 9);
      expect(calculator.pendingOperation, isNull);
    });
  });

  group('AccountingCalculator history', () {
    test('large amounts with a fraction show no floating-point noise', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '1234567.1');
      calculator.chooseOperation(CalculatorOperation.add);
      calculator.inputDigit('1');
      calculator.calculate();

      expect(calculator.history.first.expression, '1,234,567.1 + 1');
      expect(
        AccountingCalculator.formatAccounting(calculator.history.first.result),
        '৳1,234,568.1',
      );
      expect(AccountingCalculator.formatNumber(12345678.3), '12,345,678.3');
      expect(AccountingCalculator.formatNumber(123456789.12), '123,456,789.12');
      expect(
        AccountingCalculator.formatNumber(999999999999.99),
        '999,999,999,999.99',
      );
      // Small results keep their ten fraction digits.
      expect(AccountingCalculator.formatNumber(2 / 3), '0.6666666667');
    });

    test('keeps a compact newest-first history and clears it independently',
        () {
      final calculator = AccountingCalculator(historyLimit: 3);

      for (var value = 1; value <= 5; value++) {
        calculator.clear();
        _enter(calculator, '$value');
        calculator.chooseOperation(CalculatorOperation.add);
        calculator.inputDigit('1');
        calculator.calculate();
      }

      expect(calculator.history, hasLength(3));
      expect(calculator.history.first.expression, '5 + 1');
      expect(calculator.history.last.expression, '3 + 1');

      calculator.clear();
      expect(calculator.history, hasLength(3));
      calculator.clearHistory();
      expect(calculator.history, isEmpty);
    });

    test('can reuse a previous result', () {
      final calculator = AccountingCalculator();

      calculator.inputDigit('4');
      calculator.chooseOperation(CalculatorOperation.multiply);
      calculator.inputDigit('5');
      calculator.calculate();
      final previous = calculator.history.first;

      calculator.clear();
      calculator.useHistoryResult(previous);
      calculator.chooseOperation(CalculatorOperation.add);
      calculator.inputDigit('2');
      calculator.calculate();

      expect(calculator.value, 22);
    });
  });

  testWidgets('calculator page is usable on a compact screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: AccountingCalculatorPage()),
      ),
    );

    expect(find.text('Accounting calculator'), findsOneWidget);
    expect(find.text('Recent calculations'), findsOneWidget);
    expect(find.byKey(const ValueKey('calculator-display')), findsOneWidget);
    expect(find.text('৳0'), findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('3'));
    await tester.tap(find.text('='));
    await tester.pump();

    expect(find.text('৳5'), findsWidgets);
    expect(find.text('2 + 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('AccountingCalculator decimal results', () {
    test('sums and differences of money come out exact', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '1050.3');
      calculator.chooseOperation(CalculatorOperation.subtract);
      _enter(calculator, '1000.1');
      calculator.calculate();
      expect(calculator.value, 50.2);
      expect(calculator.rawEntry, '50.2');

      calculator.clear();
      _enter(calculator, '5000.75');
      calculator.chooseOperation(CalculatorOperation.subtract);
      _enter(calculator, '4999.9');
      calculator.calculate();
      expect(calculator.value, 0.85);
    });

    test('products and percentages come out exact', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '0.1');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '3');
      calculator.calculate();
      expect(calculator.value, 0.3);

      calculator.clear();
      _enter(calculator, '1050.3');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '7');
      calculator.applyPercent();
      expect(calculator.value, 73.521);
    });

    test('a digit after % or ± on a result starts a new number', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '200');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '10');
      calculator.applyPercent();
      expect(calculator.value, 20);
      calculator.inputDigit('5');
      expect(calculator.value, 5);

      calculator.clear();
      _enter(calculator, '12');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '3');
      calculator.calculate();
      calculator.toggleSign();
      expect(calculator.value, -15);
      calculator.inputDigit('4');
      expect(calculator.value, 4);
    });

    test('a chosen history row shows its own calculation', () {
      final calculator = AccountingCalculator();
      _enter(calculator, '2');
      calculator.chooseOperation(CalculatorOperation.add);
      _enter(calculator, '3');
      calculator.calculate();
      _enter(calculator, '10');
      calculator.chooseOperation(CalculatorOperation.multiply);
      _enter(calculator, '4');
      calculator.calculate();

      final older = calculator.history.last;
      calculator.useHistoryResult(older);
      expect(calculator.value, 5);
      expect(calculator.expressionText, '${older.expression} =');
    });
  });
}
