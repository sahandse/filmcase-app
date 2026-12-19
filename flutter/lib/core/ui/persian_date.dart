/// Persian (Jalali) date and number helpers used across the app.
///
/// The conversion uses the arithmetic Jalali algorithm (jalaali-js) so it
/// does not need extra locale data or network access.
library;

const List<String> persianMonthNames = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

const List<String> _persianWeekdays = [
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
  'شنبه',
  'یکشنبه',
];

final List<String> _latinDigits = [
  for (var i = 0; i < 10; i++) '$i',
];
const List<String> _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

String toPersianDigits(Object? value) {
  var text = value?.toString() ?? '';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(_latinDigits[i], _persianDigits[i]);
  }
  return text;
}

int _div(int a, int b) => (a / b).truncate();
int _mod(int a, int b) => a - _div(a, b) * b;

const List<int> _jalaliBreaks = [
  -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210, 1635, 2060, 2097,
  2192, 2262, 2324, 2394, 2456, 3178,
];

({int leap, int gy, int march}) _jalCal(int jy) {
  final gy = jy + 621;
  var leapJ = -14;
  var jp = _jalaliBreaks.first;
  var jump = 0;
  var i = 1;
  for (; i < _jalaliBreaks.length; i += 1) {
    final jm = _jalaliBreaks[i];
    jump = jm - jp;
    if (jy < jm) break;
    leapJ = leapJ + _div(jump, 33) * 8 + _div(_mod(jump, 33), 4);
    jp = jm;
  }
  var n = jy - jp;
  leapJ = leapJ + _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4);
  if (_mod(jump, 33) == 4 && jump - n == 4) leapJ += 1;
  final leapG = _div(gy, 4) - _div((_div(gy, 100) + 1) * 3, 4) - 150;
  final march = 20 + leapJ - leapG;
  if (jump - n < 6) n = n - jump + _div(jump + 4, 33) * 33;
  var leap = _mod(_mod(n + 1, 33) - 1, 4);
  if (leap == -1) leap = 4;
  return (leap: leap, gy: gy, march: march);
}

int _g2d(int gy, int gm, int gd) {
  var d = _div((gy + _div(gm - 8, 6) + 100100) * 1461, 4) +
      _div(153 * _mod(gm + 9, 12) + 2, 5) +
      gd -
      34840408;
  d = d - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752;
  return d;
}

({int gy, int gm, int gd}) _d2g(int jdn) {
  var j = 4 * jdn + 139361631;
  j = j + _div(_div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908;
  final i = _div(_mod(j, 1461), 4) * 5 + 308;
  final gd = _div(_mod(i, 153), 5) + 1;
  final gm = _mod(_div(i, 153), 12) + 1;
  final gy = _div(j, 1461) - 100100 + _div(8 - gm, 6);
  return (gy: gy, gm: gm, gd: gd);
}

/// Converts a Gregorian date to the Persian calendar.
({int jy, int jm, int jd}) gregorianToJalali(int gy, int gm, int gd) {
  final jdn = _g2d(gy, gm, gd);
  var jy = _d2g(jdn).gy - 621;
  final r = _jalCal(jy);
  final jdn1f = _g2d(r.gy, 3, r.march);
  var k = jdn - jdn1f;
  if (k >= 0) {
    if (k <= 185) {
      return (jy: jy, jm: 1 + _div(k, 31), jd: _mod(k, 31) + 1);
    }
    k -= 186;
  } else {
    jy -= 1;
    k += 179;
    if (r.leap == 1) k += 1;
  }
  return (jy: jy, jm: 7 + _div(k, 30), jd: _mod(k, 30) + 1);
}

/// Returns the Persian calendar year for a Gregorian calendar year.
int? persianYearFromGregorian(int? year) {
  if (year == null || year < 1900 || year > 2200) return null;
  return gregorianToJalali(year, 6, 15).jy;
}

/// Example: 2026-12-23 -> «۲ دی ۱۴۰۵».
String persianDateLabel(
  DateTime date, {
  bool includeWeekday = false,
  bool includeGregorian = false,
}) {
  final local = date.toLocal();
  final j = gregorianToJalali(local.year, local.month, local.day);
  final label = '${toPersianDigits(j.jd)} ${persianMonthNames[j.jm - 1]} ${toPersianDigits(j.jy)}';
  final parts = <String>[
    if (includeWeekday) _persianWeekdays[local.weekday - 1],
    label,
    if (includeGregorian)
      '${local.year.toString().padLeft(4, '0')}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}',
  ];
  return parts.join(' • ');
}

/// Compact Persian year shown on posters, for example 2026 -> «۱۴۰۵».
String persianYearLabel(int? gregorianYear) {
  final jy = persianYearFromGregorian(gregorianYear);
  return jy == null ? '' : toPersianDigits(jy);
}

String persianNumberLabel(num value, {int fractionDigits = 0}) {
  final fixed = value.toStringAsFixed(fractionDigits);
  final parts = fixed.split('.');
  final digits = parts.first.replaceAll('-', '');
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('٬');
    grouped.write(digits[i]);
  }
  final sign = value < 0 ? '−' : '';
  return '$sign${toPersianDigits(grouped.toString())}${parts.length > 1 ? '٫${toPersianDigits(parts[1])}' : ''}';
}

/// Formats box office values from the API or OMDb.
///
/// `$7,040,977` becomes «۷٬۰۴۰٬۹۷۷ دلار». Other currencies are kept.
String? formatBoxOffice(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty || value.toUpperCase() == 'N/A') return null;
  final match = RegExp(r'^\$?\s*([\d,]+)\s*(million|billion|thousand)?$', caseSensitive: false).firstMatch(value);
  if (match != null && (value.startsWith(r'$') || RegExp(r'^[\d,]+$').hasMatch(value))) {
    final multiplier = switch (match.group(2)?.toLowerCase()) {
      'billion' => 1000000000,
      'million' => 1000000,
      'thousand' => 1000,
      _ => 1,
    };
    final number = int.tryParse(match.group(1)!.replaceAll(',', ''));
    if (number != null) return '${persianNumberLabel(number * multiplier)} دلار';
  }
  return toPersianDigits(value);
}
