import 'package:intl/intl.dart';

final _currency = NumberFormat.decimalPattern('en');

String formatMoney(num value) => '৳${_currency.format(value)}';

String formatDate(DateTime value) => DateFormat('dd MMM yyyy').format(value);

String normalizeBangladeshPhone(String value) {
  var digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('880')) return digits;
  if (digits.startsWith('0')) return '88$digits';
  if (digits.startsWith('1')) return '880$digits';
  return digits;
}
