import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/core/ui/persian_date.dart';

void main() {
  test('Gregorian dates convert to the Persian calendar', () {
    expect(persianDateLabel(DateTime(2024, 3, 20)), '۱ فروردین ۱۴۰۳');
    expect(persianDateLabel(DateTime(2026, 3, 21)), '۱ فروردین ۱۴۰۵');
    expect(persianDateLabel(DateTime(2026, 12, 23)), '۲ دی ۱۴۰۵');
    expect(persianDateLabel(DateTime(2026, 12, 19)), '۲۸ آذر ۱۴۰۵');
    expect(persianDateLabel(DateTime(2025, 1, 1)), '۱۲ دی ۱۴۰۳');
    expect(persianDateLabel(DateTime(2026, 6, 1)), '۱۱ خرداد ۱۴۰۵');
  });
  test('poster year uses Persian calendar year', () {
    expect(persianYearLabel(2026), '۱۴۰۵');
    expect(persianYearLabel(2022), '۱۴۰۱');
    expect(persianYearLabel(null), '');
  });
  test('box office values are shown in Persian with thousands separators', () {
    expect(formatBoxOffice(r'$7,040,977'), '۷٬۰۴۰٬۹۷۷ دلار');
    expect(formatBoxOffice('N/A'), isNull);
    expect(formatBoxOffice(''), isNull);
    expect(formatBoxOffice('۱۲ میلیون'), '۱۲ میلیون');
  });
  test('numbers and digits use Persian glyphs', () {
    expect(toPersianDigits('8.2'), '۸.۲');
    expect(persianNumberLabel(7040977), '۷٬۰۴۰٬۹۷۷');
  });
}
