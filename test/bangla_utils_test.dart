import 'package:flutter_test/flutter_test.dart';
import 'package:cash_khorocher_khata/core/bangla_utils.dart';

void main() {
  test('converts digits between English and Bangla', () {
    expect(toBanglaDigits('1234567890'), '১২৩৪৫৬৭৮৯০');
    expect(toEnglishDigits('১২৩৪৫৬৭৮৯০'), '1234567890');
  });

  test('parses localized Bangla and English amounts', () {
    expect(parseLocalizedAmount('৳১,২৫০.৫০'), 1250.5);
    expect(parseLocalizedAmount('500'), 500.0);
    expect(parseLocalizedAmount('-10'), isNull);
    expect(parseLocalizedAmount(''), isNull);
  });

  test('formats currency with Taka symbol', () {
    expect(formatCurrency(1250, useBanglaDigits: true), '৳১,২৫০');
    expect(formatCurrency(1250, useBanglaDigits: false), '৳1,250');
  });

  test('escapes CSV values with commas or quotes', () {
    expect(escapeCsvField('বাজার, চাল'), '"বাজার, চাল"');
    expect(escapeCsvField('ক্যাশ'), 'ক্যাশ');
  });
}
