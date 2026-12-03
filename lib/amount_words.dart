import 'l10n/l10n.dart';

/// Taka amounts spelled out, the way a cash memo or cheque carries them:
/// "One lakh twenty-five thousand taka only", or "এক লক্ষ পঁচিশ হাজার টাকা
/// মাত্র" in Bangla.
///
/// A figure typed with one zero too many reads as a different sentence, so
/// the entry form shows this under the amount before it is saved. Both
/// languages group the way Bangladesh counts: thousand, lakh, crore.
///
/// [value] is rounded to whole poisha; its sign is ignored. [bangla] defaults
/// to the app language.
String amountInWords(num value, {bool? bangla}) {
  final useBangla = bangla ?? L10n.isBangla;
  if (!value.isFinite) return '';
  final poishaTotal = (value.abs() * 100).round();
  final taka = poishaTotal ~/ 100;
  final poisha = poishaTotal % 100;
  return useBangla ? _banglaAmount(taka, poisha) : _englishAmount(taka, poisha);
}

const int _crore = 10000000;
const int _lakh = 100000;

// ---------------------------------------------------------------- English --

const List<String> _enOnes = [
  'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
  'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
  'sixteen', 'seventeen', 'eighteen', 'nineteen', //
];

const List<String> _enTens = [
  '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty',
  'ninety', //
];

String _enBelowHundred(int n) {
  if (n < 20) return _enOnes[n];
  final tens = _enTens[n ~/ 10];
  final ones = n % 10;
  return ones == 0 ? tens : '$tens-${_enOnes[ones]}';
}

String _englishNumber(int n) {
  if (n == 0) return _enOnes[0];
  final parts = <String>[];
  // More than 99 crore is counted in crore again: "one hundred two crore".
  final crore = n ~/ _crore;
  if (crore > 0) parts.add('${_englishNumber(crore)} crore');
  final lakh = n % _crore ~/ _lakh;
  if (lakh > 0) parts.add('${_enBelowHundred(lakh)} lakh');
  final thousand = n % _lakh ~/ 1000;
  if (thousand > 0) parts.add('${_enBelowHundred(thousand)} thousand');
  final hundred = n % 1000 ~/ 100;
  if (hundred > 0) parts.add('${_enOnes[hundred]} hundred');
  final rest = n % 100;
  if (rest > 0) parts.add(_enBelowHundred(rest));
  return parts.join(' ');
}

String _englishAmount(int taka, int poisha) {
  final words = poisha == 0
      ? '${_englishNumber(taka)} taka only'
      : taka == 0
          ? '${_enBelowHundred(poisha)} poisha only'
          : '${_englishNumber(taka)} taka and '
              '${_enBelowHundred(poisha)} poisha only';
  return words[0].toUpperCase() + words.substring(1);
}

// ----------------------------------------------------------------- Bangla --

/// Bangla has a word of its own for every number up to ninety-nine.
const List<String> _bnBelowHundred = [
  'শূন্য', 'এক', 'দুই', 'তিন', 'চার', 'পাঁচ', 'ছয়', 'সাত', 'আট', 'নয়', //
  'দশ', 'এগারো', 'বারো', 'তেরো', 'চৌদ্দ', 'পনেরো', 'ষোলো', 'সতেরো', 'আঠারো',
  'উনিশ', //
  'বিশ', 'একুশ', 'বাইশ', 'তেইশ', 'চব্বিশ', 'পঁচিশ', 'ছাব্বিশ', 'সাতাশ', 'আটাশ',
  'উনত্রিশ', //
  'ত্রিশ', 'একত্রিশ', 'বত্রিশ', 'তেত্রিশ', 'চৌত্রিশ', 'পঁয়ত্রিশ', 'ছত্রিশ',
  'সাঁইত্রিশ', 'আটত্রিশ', 'উনচল্লিশ', //
  'চল্লিশ', 'একচল্লিশ', 'বিয়াল্লিশ', 'তেতাল্লিশ', 'চুয়াল্লিশ', 'পঁয়তাল্লিশ',
  'ছেচল্লিশ', 'সাতচল্লিশ', 'আটচল্লিশ', 'উনপঞ্চাশ', //
  'পঞ্চাশ', 'একান্ন', 'বায়ান্ন', 'তিপ্পান্ন', 'চুয়ান্ন', 'পঞ্চান্ন',
  'ছাপ্পান্ন',
  'সাতান্ন', 'আটান্ন', 'উনষাট', //
  'ষাট', 'একষট্টি', 'বাষট্টি', 'তেষট্টি', 'চৌষট্টি', 'পঁয়ষট্টি', 'ছেষট্টি',
  'সাতষট্টি', 'আটষট্টি', 'উনসত্তর', //
  'সত্তর', 'একাত্তর', 'বাহাত্তর', 'তিয়াত্তর', 'চুয়াত্তর', 'পঁচাত্তর',
  'ছিয়াত্তর',
  'সাতাত্তর', 'আটাত্তর', 'উনআশি', //
  'আশি', 'একাশি', 'বিরাশি', 'তিরাশি', 'চুরাশি', 'পঁচাশি', 'ছিয়াশি', 'সাতাশি',
  'আটাশি', 'উননব্বই', //
  'নব্বই', 'একানব্বই', 'বিরানব্বই', 'তিরানব্বই', 'চুরানব্বই', 'পঁচানব্বই',
  'ছিয়ানব্বই', 'সাতানব্বই', 'আটানব্বই', 'নিরানব্বই', //
];

String _banglaNumber(int n) {
  if (n == 0) return _bnBelowHundred[0];
  final parts = <String>[];
  final crore = n ~/ _crore;
  if (crore > 0) parts.add('${_banglaNumber(crore)} কোটি');
  final lakh = n % _crore ~/ _lakh;
  if (lakh > 0) parts.add('${_bnBelowHundred[lakh]} লক্ষ');
  final thousand = n % _lakh ~/ 1000;
  if (thousand > 0) parts.add('${_bnBelowHundred[thousand]} হাজার');
  final hundred = n % 1000 ~/ 100;
  // Written as one word: একশত, পাঁচশত.
  if (hundred > 0) parts.add('${_bnBelowHundred[hundred]}শত');
  final rest = n % 100;
  if (rest > 0) parts.add(_bnBelowHundred[rest]);
  return parts.join(' ');
}

String _banglaAmount(int taka, int poisha) => poisha == 0
    ? '${_banglaNumber(taka)} টাকা মাত্র'
    : taka == 0
        ? '${_bnBelowHundred[poisha]} পয়সা মাত্র'
        : '${_banglaNumber(taka)} টাকা ${_bnBelowHundred[poisha]} পয়সা মাত্র';
