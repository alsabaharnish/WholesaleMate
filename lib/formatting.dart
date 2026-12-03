import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:intl/intl.dart';

import 'l10n/l10n.dart';

// English output never depends on Intl.defaultLocale, which follows the app
// language. English dates use en_US, whose symbols are built into intl.
final NumberFormat _whole = NumberFormat('#,##0', 'en');
// Money with a fractional part always shows both poisha digits, as in Bangla.
final NumberFormat _fractional = NumberFormat('#,##0.00', 'en');
final NumberFormat _compact = NumberFormat.compact(locale: 'en');

// Bangla uses Bengali digits and the Bangladeshi lakh/crore grouping, e.g.
// ১২,৩৪,৫৬৭.৫০. Number symbols ship with intl and need no initialisation.
final NumberFormat _bnWhole = NumberFormat('#,##,##0', 'bn');
final NumberFormat _bnFractional = NumberFormat('#,##,##0.00', 'bn');
final NumberFormat _bnCompact = NumberFormat('#,##,##0.#', 'bn');

const String taka = '৳';

const int _bengaliZero = 0x09E6;

/// Writes Bengali digits (০–৯) in [text] as ASCII digits (0–9).
///
/// Numbers are stored with ASCII digits, so anything typed or pasted from a
/// Bangla keyboard is converted before it is compared or saved.
String asciiDigits(String text) {
  final out = StringBuffer();
  for (final unit in text.codeUnits) {
    out.writeCharCode(unit >= _bengaliZero && unit <= _bengaliZero + 9
        ? 0x30 + unit - _bengaliZero
        : unit);
  }
  return out.toString();
}

/// A search box's text as the list filters expect it: trimmed, lower-cased
/// and with ASCII digits, so "০১৭১১" finds a number saved as "01711".
String normalizeSearchQuery(String text) =>
    asciiDigits(text.trim().toLowerCase());

/// Writes ASCII digits in [text] as Bengali digits (০–৯) when the app is in
/// Bangla; otherwise returns [text] unchanged. For counts, percentages and
/// page numbers shown on screen, never for values placed in editable fields.
String localizeDigits(String text) {
  if (!L10n.isBangla) return text;
  final out = StringBuffer();
  for (final unit in text.codeUnits) {
    out.writeCharCode(
        unit >= 0x30 && unit <= 0x39 ? _bengaliZero + unit - 0x30 : unit);
  }
  return out.toString();
}

/// A whole number for display, e.g. `12` or `১২`.
String formatCount(int value) => localizeDigits('$value');

/// A share such as `0.16` as `16%` (`১৬%` in Bangla).
String formatPercent(double fraction) =>
    localizeDigits('${(fraction * 100).round()}%');

final Map<String, DateFormat> _englishDates = {};
final Map<String, DateFormat> _banglaDates = {};

/// [pattern] in the app language. Bangla month and day names need intl's date
/// data, which the app loads through flutter_localizations; where it is not
/// loaded (plain Dart tests), dates fall back to English instead of failing.
DateFormat _dateFormat(String pattern) {
  if (L10n.isBangla) {
    final cached = _banglaDates[pattern];
    if (cached != null) return cached;
    try {
      final format = DateFormat(pattern, 'bn');
      format.format(DateTime(2000));
      return _banglaDates[pattern] = format;
    } catch (_) {
      // Locale data not initialised yet; use English for now.
    }
  }
  return _englishDates[pattern] ??= DateFormat(pattern, 'en_US');
}

/// Formats [value] with an intl [pattern] such as `d MMM` in the app language.
String formatDateWith(String pattern, DateTime value) =>
    _dateFormat(pattern).format(value);

/// Formats an amount as Taka, hiding the decimal part when it is zero so the
/// common whole-number case stays compact.
String formatMoney(num value) {
  final rounded = (value * 100).round() / 100;
  final whole = rounded == rounded.roundToDouble();
  final formatted = L10n.isBangla
      ? (whole ? _bnWhole : _bnFractional).format(rounded)
      : (whole ? _whole : _fractional).format(rounded);
  return '$taka$formatted';
}

/// Short form for dashboard tiles where space is tight, e.g. `৳1.2M`, or
/// `৳১২ লাখ` in Bangla.
String formatCompactMoney(num value) {
  if (value.abs() < 100000) return formatMoney(value);
  if (!L10n.isBangla) return '$taka${_compact.format(value)}';
  final lakh = (value / 100000 * 10).round() / 10;
  if (lakh.abs() < 100) {
    return '$taka${L10n.current.fmtLakh(_bnCompact.format(lakh))}';
  }
  final crore = (value / 10000000 * 10).round() / 10;
  return '$taka${L10n.current.fmtCrore(_bnCompact.format(crore))}';
}

/// Strips trailing zeros so an opening balance of `5000.0` edits as `5000`.
/// Always ASCII digits, because the result fills an editable field.
///
/// Rounded to the poisha: a stored float such as `0.30000000000000004`, or a
/// legacy balance with more than two decimals, would otherwise fill the field
/// with a value the form's own two-decimal check rejects.
String formatAmountForInput(num value) {
  if (value == 0 || !value.isFinite) return '';
  final fixed = value.toStringAsFixed(2);
  if (fixed == '0.00' || fixed == '-0.00') return '';
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

String formatDate(DateTime value) => formatDateWith('dd MMM yyyy', value);

/// `1 Nov 2026 – 23 Nov 2026`, or a single date when both are the same day.
String formatDateRange(DateTime start, DateTime end) {
  final first = DateTime(start.year, start.month, start.day);
  final last = DateTime(end.year, end.month, end.day);
  return first == last
      ? formatDate(first)
      : '${formatDate(first)} – ${formatDate(last)}';
}

/// Groups ledger entries with a friendly heading.
String formatDayLabel(DateTime value, {DateTime? now}) {
  final today = _startOfDay(now ?? DateTime.now());
  final day = _startOfDay(value);
  // Counted on UTC calendar days: across a daylight-saving change a local
  // day lasts 23 or 25 hours, and `inDays` would call yesterday "Today".
  final difference = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(day.year, day.month, day.day))
      .inDays;
  if (difference == 0) return L10n.current.commonToday;
  if (difference == 1) return L10n.current.commonYesterday;
  if (difference > 1 && difference < 7) return formatDateWith('EEEE', value);
  return day.year == today.year
      ? formatDateWith('dd MMM', value)
      : formatDate(value);
}

DateTime _startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Converts a locally written Bangladeshi mobile number into the international
/// form expected by `wa.me` and `tel:` links.
String normalizeBangladeshPhone(String value) {
  // Bangla digits are converted first, or `\D` would strip them all.
  final text = asciiDigits(value).trim();
  var digits = text.replaceAll(RegExp(r'\D'), '');
  // `00` is the international dialling prefix, the same as a leading `+`.
  final international = text.startsWith('+') || digits.startsWith('00');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.isEmpty) return digits;
  // "+880 01712-345678": the local trunk 0 typed after the country code.
  // No Bangladeshi number continues 880 with a 0, and WhatsApp and SMS
  // refuse it with one.
  if (digits.startsWith('8800')) return '880${digits.substring(4)}';
  if (digits.startsWith('880')) return digits;
  // A number written with its own country code (a customer abroad, such as
  // "+1 415…") is already complete. Only one that goes on with a 0 is a
  // local number with a stray plus.
  if (international && !digits.startsWith('0')) return digits;
  if (digits.startsWith('0')) return '88$digits';
  if (digits.startsWith('1')) return '880$digits';
  return digits;
}

/// Customer due reminder text shared by the app and tests so punctuation and
/// the optional business signature cannot silently drift apart. Written in
/// the app language: romanised Bangla in English mode, Bangla script in Bangla.
String composeDueReminder({
  required String ownerName,
  required double due,
  required String businessName,
}) {
  final l10n = L10n.current;
  final signature = businessName.trim();
  final closing = signature.isEmpty
      ? l10n.fmtReminderThanks
      : l10n.fmtReminderThanksSigned(signature);
  return l10n.fmtDueReminder(ownerName.trim(), formatMoney(due), closing);
}

/// Confirmation sent to a customer after a sale or payment is recorded, so
/// both sides agree on the entry and on what is still owed.
///
/// [balance] is the customer's signed balance at that store *now*: positive is
/// a due, negative an advance. Written in the app language like the reminder.
String composeEntryReceipt({
  required String ownerName,
  required bool isSell,
  required double amount,
  required DateTime date,
  required double balance,
  required String businessName,
  String paymentMethod = '',
}) {
  final l10n = L10n.current;
  final signature = businessName.trim();
  final closing = signature.isEmpty
      ? l10n.fmtReminderThanks
      : l10n.fmtReminderThanksSigned(signature);
  final day = formatDate(date);
  final money = formatMoney(amount);
  final method = paymentMethod.trim();
  final body = isSell
      ? l10n.fmtReceiptSale(day, money)
      : method.isEmpty
          ? l10n.fmtReceiptPayment(day, money)
          : l10n.fmtReceiptPaymentBy(
              day,
              money,
              paymentMethodLabel(l10n, method),
            );
  final standing = balance > 0
      ? l10n.fmtReceiptBalanceDue(formatMoney(balance))
      : balance < 0
          ? l10n.fmtReceiptBalanceAdvance(formatMoney(-balance))
          : l10n.fmtReceiptBalanceSettled;
  return l10n.fmtReceipt(ownerName.trim(), body, standing, closing);
}

/// How a stored payment method is shown. The stored value (for example
/// 'Cash') never changes; only its label is translated. Brand names and
/// methods saved by older versions are shown as they were saved.
String paymentMethodLabel(AppLocalizations l10n, String method) =>
    switch (method.trim()) {
      'Cash' => l10n.dialogPaymentMethodCash,
      'Bank transfer' => l10n.dialogPaymentMethodBankTransfer,
      'Cheque' => l10n.dialogPaymentMethodCheque,
      'Other' => l10n.dialogPaymentMethodOther,
      final other => other,
    };

/// How a promised payment day reads beside a due: "Promised to pay today",
/// "... on 15 Dec 2026", or how long ago the day passed unpaid.
///
/// [daysUntil] is the number of calendar days from today to [promised]:
/// zero today, negative once the day has passed.
String promiseLabel(AppLocalizations l10n, DateTime promised, int daysUntil) {
  if (daysUntil < 0) return l10n.termsPromiseMissed(-daysUntil);
  if (daysUntil == 0) return l10n.termsPromisedToday;
  if (daysUntil == 1) return l10n.termsPromisedTomorrow;
  return l10n.termsPromisedOn(formatDate(promised));
}

/// The first letter used for avatars, safe for empty names.
String initialOf(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.characters.first.toUpperCase();
}

/// Keeps only [allowed] characters, first converting Bengali digits (০–৯) to
/// 0–9 so numbers typed or pasted from a Bangla keyboard are not dropped.
class DigitInputFormatter extends TextInputFormatter {
  DigitInputFormatter(this.allowed);

  /// Characters accepted after conversion, e.g. `RegExp(r'[0-9.]')`.
  final RegExp allowed;

  /// Amounts: digits and a decimal point.
  static final amount = DigitInputFormatter(RegExp(r'[0-9.]'));

  /// Phone numbers: digits, plus, hyphen and spaces.
  static final phone = DigitInputFormatter(RegExp(r'[0-9+\-\s]'));

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final selection = newValue.selection;
    var base = selection.baseOffset;
    var extent = selection.extentOffset;
    final out = StringBuffer();
    var changed = false;
    for (var i = 0; i < text.length; i++) {
      var unit = text.codeUnitAt(i);
      if (unit >= _bengaliZero && unit <= _bengaliZero + 9) {
        unit = 0x30 + unit - _bengaliZero;
        changed = true;
      }
      final char = String.fromCharCode(unit);
      if (allowed.hasMatch(char)) {
        out.write(char);
        continue;
      }
      changed = true;
      if (i < selection.baseOffset) base--;
      if (i < selection.extentOffset) extent--;
    }
    // Leave untouched input alone, including the keyboard's composing range.
    if (!changed) return newValue;
    return TextEditingValue(
      text: out.toString(),
      selection: selection.isValid
          ? TextSelection(baseOffset: base, extentOffset: extent)
          : selection,
    );
  }
}
