import 'package:intl/intl.dart';

final NumberFormat _whole = NumberFormat('#,##0', 'en');
final NumberFormat _fractional = NumberFormat('#,##0.##', 'en');
final NumberFormat _compact = NumberFormat.compact(locale: 'en');
final DateFormat _dayMonthYear = DateFormat('dd MMM yyyy');
final DateFormat _dayMonth = DateFormat('dd MMM');

const String taka = '৳';

/// Formats an amount as Taka, hiding the decimal part when it is zero so the
/// common whole-number case stays compact.
String formatMoney(num value) {
  final rounded = (value * 100).round() / 100;
  final formatted = rounded == rounded.roundToDouble()
      ? _whole.format(rounded)
      : _fractional.format(rounded);
  return '$taka$formatted';
}

/// Short form for dashboard tiles where space is tight, e.g. `৳1.2M`.
String formatCompactMoney(num value) {
  if (value.abs() < 100000) return formatMoney(value);
  return '$taka${_compact.format(value)}';
}

/// Strips trailing zeros so an opening balance of `5000.0` edits as `5000`.
String formatAmountForInput(num value) {
  if (value == 0) return '';
  return value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}

String formatDate(DateTime value) => _dayMonthYear.format(value);

/// Groups ledger entries with a friendly heading.
String formatDayLabel(DateTime value, {DateTime? now}) {
  final today = _startOfDay(now ?? DateTime.now());
  final day = _startOfDay(value);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  if (difference > 1 && difference < 7) return DateFormat('EEEE').format(value);
  return day.year == today.year ? _dayMonth.format(value) : formatDate(value);
}

DateTime _startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Converts a locally written Bangladeshi mobile number into the international
/// form expected by `wa.me` and `tel:` links.
String normalizeBangladeshPhone(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return digits;
  if (digits.startsWith('880')) return digits;
  if (digits.startsWith('0')) return '88$digits';
  if (digits.startsWith('1')) return '880$digits';
  return digits;
}

/// Customer due reminder text shared by the app and tests so punctuation and
/// the optional business signature cannot silently drift apart.
String composeDueReminder({
  required String ownerName,
  required double due,
  required String businessName,
}) {
  final signature = businessName.trim();
  final closing = signature.isEmpty ? 'Dhonnobad.' : 'Dhonnobad,\n\n$signature';
  return 'Assalamualaikum ${ownerName.trim()} bhai,\n\n'
      'Apnar kache amar ${formatMoney(due)} taka pawna ache. '
      'Doya kore payment korar bebostha korben.\n\n$closing';
}

/// The first letter used for avatars, safe for empty names.
String initialOf(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '?';
  return trimmed.substring(0, 1).toUpperCase();
}
