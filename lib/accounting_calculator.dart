import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'formatting.dart';
import 'l10n/l10n.dart';
import 'theme.dart';
import 'widgets.dart';

enum CalculatorOperation { add, subtract, multiply, divide }

extension CalculatorOperationLabel on CalculatorOperation {
  String get symbol => switch (this) {
        CalculatorOperation.add => '+',
        CalculatorOperation.subtract => '−',
        CalculatorOperation.multiply => '×',
        CalculatorOperation.divide => '÷',
      };

  String get semanticLabel => switch (this) {
        CalculatorOperation.add => L10n.current.calcAdd,
        CalculatorOperation.subtract => L10n.current.calcSubtract,
        CalculatorOperation.multiply => L10n.current.calcMultiply,
        CalculatorOperation.divide => L10n.current.calcDivide,
      };
}

enum _CalculatorError { tooLarge, divideByZero }

@immutable
class CalculatorHistoryEntry {
  const CalculatorHistoryEntry({
    required this.expression,
    required this.result,
  });

  final String expression;
  final double result;
}

/// Stateful calculator logic kept separate from the widget tree so arithmetic
/// and input behaviour can be tested without pumping a Flutter screen.
///
/// Operations are evaluated from left to right, like a desk calculator. A
/// percentage is contextual: `200 + 10%` uses 10% of 200, while `200 × 10%`
/// treats 10% as 0.10.
class AccountingCalculator {
  AccountingCalculator({this.historyLimit = 8})
      : assert(historyLimit > 0, 'historyLimit must be positive.');

  static const int maxInputDigits = 15;
  static final NumberFormat _groupedWhole = NumberFormat('#,##0', 'en');

  /// Grouped formats indexed by the most fraction digits they show (0–10).
  static final List<NumberFormat> _groupedDecimal = List.unmodifiable([
    for (var digits = 0; digits <= 10; digits++)
      NumberFormat('#,##0', 'en')..maximumFractionDigits = digits,
  ]);
  static final NumberFormat _plainDecimal = NumberFormat('0.##########', 'en');

  final int historyLimit;
  final List<CalculatorHistoryEntry> _history = [];

  String _entry = '0';
  double? _accumulator;
  CalculatorOperation? _pendingOperation;
  bool _awaitingOperand = false;
  bool _completed = false;

  /// The expression behind a completed result, shown above it.
  String? _completedExpression;

  /// The entry holds a computed value (after `%`, or `±` on a result) rather
  /// than typed digits, so the next digit starts a new number instead of
  /// being appended to it.
  bool _entryIsResult = false;
  _CalculatorError? _error;

  double get value => double.tryParse(_entry) ?? 0;
  String get rawEntry => _entry;
  CalculatorOperation? get pendingOperation => _pendingOperation;
  bool get isAwaitingOperand => _awaitingOperand;
  bool get hasError => _error != null;

  /// The current error in the app language, so it follows a language change.
  String? get errorMessage => switch (_error) {
        null => null,
        _CalculatorError.tooLarge => L10n.current.calcTooLarge,
        _CalculatorError.divideByZero => L10n.current.calcDivideByZero,
      };
  UnmodifiableListView<CalculatorHistoryEntry> get history =>
      UnmodifiableListView(_history);

  /// The current amount as plain ASCII digits with no grouping, ready to
  /// paste into an amount field (which drops commas but not `e+15`). Null
  /// while an error is showing, when there is nothing to copy.
  String? get copyText {
    if (_error != null) return null;
    final current = value;
    if (current == 0) return '0';
    if (_entry.toLowerCase().contains('e')) {
      return _plainDecimal.format(current);
    }
    // "12." is still being typed; the point on its own means nothing.
    return _entry.endsWith('.')
        ? _entry.substring(0, _entry.length - 1)
        : _entry;
  }

  String get displayText {
    final error = errorMessage;
    if (error != null) return error;
    return '$taka${_formatEditableEntry(_entry)}';
  }

  String get expressionText {
    if (_error != null) return L10n.current.calcError;
    final operation = _pendingOperation;
    final accumulator = _accumulator;
    if (operation != null && accumulator != null) {
      return '${formatNumber(accumulator)} ${operation.symbol}';
    }
    final completed = _completedExpression;
    if (_completed && completed != null) return '$completed =';
    return L10n.current.calcCurrentAmount;
  }

  void inputDigit(String digit) {
    if (!RegExp(r'^\d$').hasMatch(digit)) {
      throw ArgumentError.value(digit, 'digit', 'Enter one digit from 0 to 9.');
    }

    _prepareForInput();
    if (_digitCount(_entry) >= maxInputDigits) return;

    if (_entry == '0') {
      _entry = digit;
    } else if (_entry == '-0') {
      _entry = digit == '0' ? '-0' : '-$digit';
    } else {
      _entry += digit;
    }
  }

  void inputDecimal() {
    _prepareForInput();
    if (_entry.contains('.')) return;
    _entry += '.';
  }

  void toggleSign() {
    if (_error != null) clear();
    if (_completed) {
      _completed = false;
      _accumulator = null;
      _pendingOperation = null;
      _entryIsResult = true;
    }
    if (_awaitingOperand) {
      _entry = '-0';
      _awaitingOperand = false;
      return;
    }
    _entry = _entry.startsWith('-') ? _entry.substring(1) : '-$_entry';
  }

  void applyPercent() {
    if (_error != null) return;
    if (_completed) {
      _completed = false;
      _accumulator = null;
      _pendingOperation = null;
    }
    if (_awaitingOperand) {
      _entry = '0';
      _awaitingOperand = false;
    }

    final current = value;
    final operation = _pendingOperation;
    final accumulator = _accumulator;
    final ofAccumulator = accumulator != null &&
        (operation == CalculatorOperation.add ||
            operation == CalculatorOperation.subtract);
    final percentage =
        ofAccumulator ? accumulator * current / 100 : current / 100;
    if (!percentage.isFinite) {
      _setError(_CalculatorError.tooLarge);
      return;
    }
    // Dividing by 100 adds exactly two decimal places to the operands'.
    final places = ofAccumulator
        ? _sumPlaces(_decimalPlaces(accumulator), _decimalPlaces(current))
        : _decimalPlaces(current);
    _entry = _rawResult(
      _roundTo(percentage, places == null ? null : places + 2),
    );
    _entryIsResult = true;
  }

  void chooseOperation(CalculatorOperation operation) {
    if (_error != null) return;

    final pending = _pendingOperation;
    if (pending != null && _awaitingOperand) {
      // Repeated operator taps change the intended operation without applying
      // the previous one to a missing right-hand operand.
      _pendingOperation = operation;
      return;
    }

    if (pending == null) {
      _accumulator = value;
    } else {
      final left = _accumulator ?? 0;
      final right = value;
      final result = _apply(left, pending, right);
      if (result == null) return;
      _record(left, pending, right, result);
      _accumulator = result;
      _entry = _rawResult(result);
    }

    _pendingOperation = operation;
    _awaitingOperand = true;
    _completed = false;
    _entryIsResult = false;
  }

  void calculate() {
    if (_error != null || _pendingOperation == null || _awaitingOperand) {
      return;
    }

    final left = _accumulator ?? 0;
    final operation = _pendingOperation!;
    final right = value;
    final result = _apply(left, operation, right);
    if (result == null) return;

    _completedExpression = _record(left, operation, right, result);
    _entry = _rawResult(result);
    _accumulator = null;
    _pendingOperation = null;
    _awaitingOperand = false;
    _completed = true;
    _entryIsResult = false;
  }

  void backspace() {
    if (_error != null) {
      clear();
      return;
    }
    if (_awaitingOperand) return;
    if (_completed) {
      _completed = false;
      _accumulator = null;
      _pendingOperation = null;
    }
    // Editing a computed value makes it the user's own entry again.
    _entryIsResult = false;

    // Scientific notation is a formatted result, not editable input. Cutting
    // an exponent digit could turn 1e-14 into 1e-1. Start a fresh entry instead.
    if (_entry.toLowerCase().contains('e')) {
      _entry = '0';
      return;
    }
    if (_entry.length <= 1 || (_entry.startsWith('-') && _entry.length == 2)) {
      _entry = '0';
      return;
    }
    _entry = _entry.substring(0, _entry.length - 1);
    if (double.tryParse(_entry) == null) _entry = '0';
  }

  /// Clears the active calculation while intentionally retaining history.
  void clear() {
    _entry = '0';
    _accumulator = null;
    _pendingOperation = null;
    _awaitingOperand = false;
    _completed = false;
    _completedExpression = null;
    _entryIsResult = false;
    _error = null;
  }

  void clearHistory() => _history.clear();

  void useHistoryResult(CalculatorHistoryEntry entry) {
    clear();
    _entry = _rawResult(entry.result);
    _completed = true;
    // Show the chosen calculation, not whichever one happens to be newest.
    _completedExpression = entry.expression;
  }

  double? _apply(
    double left,
    CalculatorOperation operation,
    double right,
  ) {
    if (operation == CalculatorOperation.divide && right == 0) {
      _setError(_CalculatorError.divideByZero);
      return null;
    }

    final raw = switch (operation) {
      CalculatorOperation.add => left + right,
      CalculatorOperation.subtract => left - right,
      CalculatorOperation.multiply => left * right,
      CalculatorOperation.divide => left / right,
    };
    if (!raw.isFinite) {
      _setError(_CalculatorError.tooLarge);
      return null;
    }
    // Binary floating point turns 1050.3 − 1000.1 into 50.19999999999993.
    // A sum or difference has no more decimal places than its operands, and a
    // product no more than both together, so rounding to that count gives the
    // exact decimal answer. A quotient has no such bound.
    final leftPlaces = _decimalPlaces(left);
    final rightPlaces = _decimalPlaces(right);
    final places = switch (operation) {
      CalculatorOperation.add ||
      CalculatorOperation.subtract =>
        leftPlaces == null || rightPlaces == null
            ? null
            : (leftPlaces > rightPlaces ? leftPlaces : rightPlaces),
      CalculatorOperation.multiply => _sumPlaces(leftPlaces, rightPlaces),
      CalculatorOperation.divide => null,
    };
    return _roundTo(raw, places);
  }

  /// Decimal places in [value]'s shortest exact representation, or null for
  /// values only written in scientific notation.
  static int? _decimalPlaces(double value) {
    final text = value.abs().toString();
    if (text.contains('e')) return null;
    final point = text.indexOf('.');
    if (point < 0) return 0;
    final fraction = text.substring(point + 1);
    return fraction == '0' ? 0 : fraction.length;
  }

  static int? _sumPlaces(int? a, int? b) =>
      a == null || b == null ? null : a + b;

  /// Rounds [value] to [places] decimals when that is meaningful, and falls
  /// back to [_normalise] otherwise.
  static double _roundTo(double value, int? places) {
    if (places == null || places > 15) return _normalise(value);
    final rounded = double.parse(value.toStringAsFixed(places));
    return rounded == 0 ? 0 : rounded;
  }

  String _record(
    double left,
    CalculatorOperation operation,
    double right,
    double result,
  ) {
    final expression =
        '${formatNumber(left)} ${operation.symbol} ${formatNumber(right)}';
    _history.insert(
      0,
      CalculatorHistoryEntry(expression: expression, result: result),
    );
    if (_history.length > historyLimit) _history.removeLast();
    return expression;
  }

  void _prepareForInput() {
    if (_error != null) clear();
    if (_completed) {
      _entry = '0';
      _accumulator = null;
      _pendingOperation = null;
      _completed = false;
    }
    if (_awaitingOperand ||
        _entryIsResult ||
        _entry.toLowerCase().contains('e')) {
      _entry = '0';
      _awaitingOperand = false;
      _entryIsResult = false;
    }
  }

  void _setError(_CalculatorError error) {
    _entry = '0';
    _accumulator = null;
    _pendingOperation = null;
    _awaitingOperand = false;
    _completed = false;
    _completedExpression = null;
    _entryIsResult = false;
    _error = error;
  }

  static int _digitCount(String value) =>
      value.codeUnits.where((unit) => unit >= 48 && unit <= 57).length;

  static double _normalise(double value) {
    if (value == 0) return 0;
    // Keep all accepted input digits and exact integer results. Rounding to
    // 12 significant digits silently changed large amounts even for × 1.
    if (value == value.roundToDouble()) return value;
    return double.parse(value.toStringAsPrecision(16));
  }

  static String _rawResult(double value) {
    if (value == 0) return '0';
    final magnitude = value.abs();
    if (magnitude >= 1e15 || magnitude < 1e-10) {
      return value.toStringAsExponential();
    }
    final result = value.toString();
    return result.endsWith('.0')
        ? result.substring(0, result.length - 2)
        : result;
  }

  static String _formatEditableEntry(String raw) {
    if (raw.toLowerCase().contains('e')) {
      return _replaceMinus(formatNumber(double.tryParse(raw) ?? 0));
    }

    final negative = raw.startsWith('-');
    final unsigned = negative ? raw.substring(1) : raw;
    final parts = unsigned.split('.');
    final whole = int.tryParse(parts.first) ?? 0;
    final grouped = _groupedWhole.format(whole);
    final hasDecimal = raw.contains('.');
    final fraction = parts.length > 1 ? parts[1] : '';
    return '${negative ? '−' : ''}$grouped'
        '${hasDecimal ? '.$fraction' : ''}';
  }

  static String formatNumber(double value) {
    if (value == 0) return '0';
    final magnitude = value.abs();
    if (magnitude >= 1e15 || magnitude < 1e-9) {
      final formatted = value.toStringAsExponential(8).replaceFirst(
            RegExp(r'\.?0+e'),
            'e',
          );
      return _replaceMinus(formatted);
    }
    // A double holds about 15 significant digits. Fraction digits beyond what
    // the whole part leaves of those print the binary error instead of the
    // amount: 1,234,568.1 read as 1,234,568.1000000001 in the history.
    final wholeDigits =
        magnitude < 1 ? 0 : magnitude.truncate().toString().length;
    final fractionDigits = (15 - wholeDigits).clamp(0, 10);
    return _replaceMinus(_groupedDecimal[fractionDigits].format(value));
  }

  static String formatAccounting(double value) =>
      '$taka${_replaceMinus(formatNumber(value))}';

  static String _replaceMinus(String value) => value.replaceFirst('-', '−');
}

class AccountingCalculatorPage extends StatefulWidget {
  const AccountingCalculatorPage({this.calculator, super.key});

  /// An injectable engine is useful for restoration and focused widget tests.
  /// When omitted, the page keeps its own in-memory calculation and history.
  final AccountingCalculator? calculator;

  @override
  State<AccountingCalculatorPage> createState() =>
      _AccountingCalculatorPageState();
}

class _AccountingCalculatorPageState extends State<AccountingCalculatorPage> {
  late AccountingCalculator _calculator;

  @override
  void initState() {
    super.initState();
    _calculator = widget.calculator ?? AccountingCalculator();
  }

  @override
  void didUpdateWidget(AccountingCalculatorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calculator != oldWidget.calculator) {
      _calculator = widget.calculator ?? AccountingCalculator();
    }
  }

  void _update(VoidCallback action) {
    setState(action);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tintedCanvas = Color.alphaBlend(
      palette.brand.withValues(alpha: dark ? 0.045 : 0.025),
      palette.canvas,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tintedCanvas, palette.canvas],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final horizontal = compact
              ? 16.0
              : constraints.maxWidth >= 1000
                  ? 32.0
                  : 24.0;
          final sideBySide =
              constraints.maxWidth >= 880 && constraints.maxHeight >= 620;

          final calculator = _CalculatorPanel(
            calculator: _calculator,
            onChanged: _update,
          );
          final history = _HistoryPanel(
            entries: _calculator.history,
            expanded: sideBySide,
            onClear: () => _update(_calculator.clearHistory),
            onUse: (entry) => _update(
              () => _calculator.useHistoryResult(entry),
            ),
          );

          final workspace = sideBySide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: calculator),
                    const SizedBox(width: 18),
                    Expanded(flex: 3, child: history),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    calculator,
                    const SizedBox(height: 16),
                    history,
                  ],
                );

          return Padding(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              compact ? 16 : 24,
              horizontal,
              0,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeader(
                      title: context.l10n.calcTitle,
                      subtitle: context.l10n.calcSubtitle,
                    ),
                    SizedBox(height: compact ? 16 : 22),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: workspace,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CalculatorPanel extends StatelessWidget {
  const _CalculatorPanel({
    required this.calculator,
    required this.onChanged,
  });

  final AccountingCalculator calculator;
  final void Function(VoidCallback action) onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = context.colors;
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;
          final panelInset = compact ? 12.0 : 20.0;
          final keyGap = compact ? 8.0 : 10.0;
          final displayStart = Color.alphaBlend(
            palette.brand.withValues(alpha: dark ? 0.1 : 0.07),
            scheme.surface,
          );
          final displayEnd = Color.alphaBlend(
            palette.brand.withValues(alpha: dark ? 0.025 : 0.018),
            palette.canvas,
          );

          return Padding(
            padding: EdgeInsets.all(panelInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedContainer(
                  duration: AppTheme.motionFast,
                  constraints: BoxConstraints(
                    minHeight: compact ? 102 : 116,
                  ),
                  padding: EdgeInsets.fromLTRB(
                    compact ? 14 : 18,
                    compact ? 14 : 16,
                    compact ? 14 : 18,
                    compact ? 13 : 15,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [displayStart, displayEnd],
                    ),
                    borderRadius: BorderRadius.circular(
                      AppTheme.radiusControl,
                    ),
                    border: Border.all(
                      color: calculator.hasError
                          ? palette.sell.withValues(alpha: 0.58)
                          : palette.brand.withValues(
                              alpha: dark ? 0.18 : 0.13,
                            ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: dark ? 0.12 : 0.035,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (!calculator.hasError)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 4),
                          child: IconButton(
                            onPressed: () => _copyResult(context),
                            tooltip: l10n.calcCopyResult,
                            color: palette.subtle,
                            icon: const Icon(Icons.copy_rounded, size: 18),
                          ),
                        ),
                      Expanded(
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          label: '${calculator.expressionText}. '
                              '${calculator.displayText}',
                          child: ExcludeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      calculator.hasError
                                          ? Icons.error_outline
                                          : Icons
                                              .account_balance_wallet_outlined,
                                      size: 15,
                                      color: calculator.hasError
                                          ? palette.sell
                                          : palette.brand,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        calculator.expressionText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.end,
                                        style:
                                            context.texts.bodySmall?.copyWith(
                                          color: calculator.hasError
                                              ? palette.sell
                                              : palette.subtle,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    calculator.displayText,
                                    key: const ValueKey('calculator-display'),
                                    style: context.texts.displaySmall?.copyWith(
                                      color: calculator.hasError
                                          ? palette.sell
                                          : null,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _keyRow(
                  [
                    _CalculatorKey.text(
                      'AC',
                      semanticLabel: l10n.calcClearCalculation,
                      kind: _CalculatorKeyKind.function,
                      onPressed: () => onChanged(calculator.clear),
                    ),
                    _CalculatorKey.text(
                      '±',
                      semanticLabel: l10n.calcToggleSign,
                      kind: _CalculatorKeyKind.function,
                      onPressed: () => onChanged(calculator.toggleSign),
                    ),
                    _CalculatorKey.text(
                      '%',
                      semanticLabel: l10n.calcPercent,
                      kind: _CalculatorKeyKind.function,
                      onPressed: () => onChanged(calculator.applyPercent),
                    ),
                    _CalculatorKey.icon(
                      Icons.backspace_outlined,
                      semanticLabel: l10n.calcBackspace,
                      kind: _CalculatorKeyKind.function,
                      onPressed: () => onChanged(calculator.backspace),
                    ),
                  ],
                  gap: keyGap,
                ),
                SizedBox(height: keyGap),
                _keyRow([
                  _digit('7'),
                  _digit('8'),
                  _digit('9'),
                  _operation(CalculatorOperation.divide),
                ], gap: keyGap),
                SizedBox(height: keyGap),
                _keyRow([
                  _digit('4'),
                  _digit('5'),
                  _digit('6'),
                  _operation(CalculatorOperation.multiply),
                ], gap: keyGap),
                SizedBox(height: keyGap),
                _keyRow([
                  _digit('1'),
                  _digit('2'),
                  _digit('3'),
                  _operation(CalculatorOperation.subtract),
                ], gap: keyGap),
                SizedBox(height: keyGap),
                _keyRow([
                  _digit('0'),
                  _CalculatorKey.text(
                    '.',
                    semanticLabel: l10n.calcDecimalPoint,
                    onPressed: () => onChanged(calculator.inputDecimal),
                  ),
                  _CalculatorKey.text(
                    '=',
                    semanticLabel: l10n.calcEquals,
                    kind: _CalculatorKeyKind.equals,
                    onPressed: () => onChanged(calculator.calculate),
                  ),
                  _operation(CalculatorOperation.add),
                ], gap: keyGap),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Copies the amount on screen so it can be pasted into a sale or payment.
  Future<void> _copyResult(BuildContext context) async {
    final text = calculator.copyText;
    if (text == null) return;
    final message = context.l10n.calcResultCopied(calculator.displayText);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    showAppMessage(context, message, tone: MessageTone.success);
  }

  _CalculatorKey _digit(String digit) => _CalculatorKey.text(
        digit,
        semanticLabel: digit,
        onPressed: () => onChanged(() => calculator.inputDigit(digit)),
      );

  _CalculatorKey _operation(CalculatorOperation operation) =>
      _CalculatorKey.text(
        operation.symbol,
        semanticLabel: operation.semanticLabel,
        kind: _CalculatorKeyKind.operation,
        selected: calculator.pendingOperation == operation &&
            calculator.isAwaitingOperand,
        onPressed: () => onChanged(
          () => calculator.chooseOperation(operation),
        ),
      );

  Widget _keyRow(List<_CalculatorKey> keys, {required double gap}) {
    return Row(
      children: [
        for (var index = 0; index < keys.length; index++) ...[
          if (index > 0) SizedBox(width: gap),
          Expanded(child: keys[index]),
        ],
      ],
    );
  }
}

enum _CalculatorKeyKind { number, function, operation, equals }

class _CalculatorKey extends StatelessWidget {
  const _CalculatorKey.text(
    this.label, {
    required this.semanticLabel,
    required this.onPressed,
    this.kind = _CalculatorKeyKind.number,
    this.selected = false,
  }) : icon = null;

  const _CalculatorKey.icon(
    this.icon, {
    required this.semanticLabel,
    required this.onPressed,
    this.kind = _CalculatorKeyKind.number,
  })  : label = null,
        selected = false;

  final String? label;
  final IconData? icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final _CalculatorKeyKind kind;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final compact = MediaQuery.sizeOf(context).width < 380;
    final isAccent = kind == _CalculatorKeyKind.operation ||
        kind == _CalculatorKeyKind.equals;
    final background = switch (kind) {
      _CalculatorKeyKind.number => Color.alphaBlend(
          palette.brand.withValues(alpha: dark ? 0.025 : 0.012),
          scheme.surface,
        ),
      _CalculatorKeyKind.function => Color.alphaBlend(
          palette.brand.withValues(alpha: dark ? 0.055 : 0.035),
          palette.canvas,
        ),
      _CalculatorKeyKind.operation =>
        selected ? palette.brand : palette.brand.withValues(alpha: 0.11),
      _CalculatorKeyKind.equals => palette.brandSolid,
    };
    final foreground = switch (kind) {
      _CalculatorKeyKind.operation when !selected => palette.brand,
      _CalculatorKeyKind.equals => onAccent(background),
      _ when isAccent && selected => onAccent(background),
      _ => scheme.onSurface,
    };

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        animationDuration: AppTheme.motionFast,
        color: background,
        elevation: kind == _CalculatorKeyKind.equals || selected ? 1.5 : 0,
        shadowColor: palette.brandSolid.withValues(alpha: 0.22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(
            color: selected
                ? palette.brand
                : kind == _CalculatorKeyKind.equals
                    ? palette.brandSolid
                    : palette.hairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: compact
                ? 52
                : context.isCompact
                    ? 56
                    : 60,
            child: Center(
              child: icon == null
                  ? Text(
                      label!,
                      style: TextStyle(
                        color: foreground,
                        fontSize: compact ? 19 : 20,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : Icon(icon, color: foreground, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel({
    required this.entries,
    required this.expanded,
    required this.onClear,
    required this.onUse,
  });

  final List<CalculatorHistoryEntry> entries;
  final bool expanded;
  final VoidCallback onClear;
  final ValueChanged<CalculatorHistoryEntry> onUse;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final list = entries.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.brand.withValues(alpha: 0.075),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: palette.brand.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      size: 22,
                      color: palette.brand,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.calcHistoryEmptyTitle,
                    style: context.texts.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.calcHistoryEmptyMessage,
                    textAlign: TextAlign.center,
                    style: context.texts.bodySmall?.copyWith(
                      color: palette.subtle,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          )
        : ListView.separated(
            shrinkWrap: !expanded,
            physics: expanded
                ? const ClampingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
            itemCount: entries.length,
            separatorBuilder: (_, __) => Divider(
              color: palette.hairline,
              indent: 4,
              endIndent: 4,
            ),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final result = AccountingCalculator.formatAccounting(
                entry.result,
              );
              return Semantics(
                button: true,
                label: l10n.calcUseHistory(entry.expression, result),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  onTap: () => onUse(entry),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.expression,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.bodySmall?.copyWith(
                                  color: palette.subtle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                result,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: palette.brand.withValues(alpha: 0.075),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSmall,
                            ),
                          ),
                          child: Icon(
                            Icons.north_west_rounded,
                            size: 15,
                            color: palette.brand,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 10, 12),
            child: SectionHeader(
              title: l10n.calcHistoryTitle,
              subtitle: entries.isEmpty
                  ? l10n.calcHistorySessionOnly
                  : l10n.calcHistorySavedCount(formatCount(entries.length)),
              icon: Icons.history_rounded,
              trailing: entries.isEmpty
                  ? null
                  : TextButton(
                      onPressed: onClear,
                      child: Text(l10n.calcClear),
                    ),
            ),
          ),
          if (expanded) Expanded(child: list) else list,
          if (entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: palette.canvas,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  border: Border.all(color: palette.hairline),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.touch_app_outlined,
                      size: 15,
                      color: palette.subtle,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.calcTapToReuse,
                        style: context.texts.bodySmall?.copyWith(
                          color: palette.subtle,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
