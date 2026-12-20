import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const String kCurrencySymbol = '৳';

const List<String> kExpenseCategories = [
  'বাজার',
  'খাবার',
  'যাতায়াত',
  'বাড়ি ভাড়া',
  'বিদ্যুৎ ও বিল',
  'চিকিৎসা',
  'শিক্ষা',
  'দোকান খরচ',
  'অন্যান্য',
];

const List<String> kIncomeCategories = [
  'বেতন',
  'ব্যবসা',
  'বিক্রয়',
  'বকেয়া আদায়',
  'উপহার / অনুদান',
  'অন্যান্য',
];

const List<String> kPaymentMethods = [
  'ক্যাশ',
  'বিকাশ',
  'নগদ',
  'রকেট',
  'ব্যাংক',
];

const Map<String, String> _enToBnDigits = {
  '0': '০',
  '1': '১',
  '2': '২',
  '3': '৩',
  '4': '৪',
  '5': '৫',
  '6': '৬',
  '7': '৭',
  '8': '৮',
  '9': '৯',
};

const Map<String, String> _bnToEnDigits = {
  '০': '0',
  '১': '1',
  '২': '2',
  '৩': '3',
  '৪': '4',
  '৫': '5',
  '৬': '6',
  '৭': '7',
  '৮': '8',
  '৯': '9',
};

String toBanglaDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_enToBnDigits[ch] ?? ch);
  }
  return buffer.toString();
}

String toEnglishDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_bnToEnDigits[ch] ?? ch);
  }
  return buffer.toString();
}

String localizeDigits(String input, {required bool useBanglaDigits}) {
  return useBanglaDigits ? toBanglaDigits(input) : toEnglishDigits(input);
}

double? parseLocalizedAmount(String raw) {
  final normalized = toEnglishDigits(raw)
      .replaceAll(',', '')
      .replaceAll(kCurrencySymbol, '')
      .trim();
  if (normalized.isEmpty) return null;
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite || value <= 0) return null;
  return value;
}

double parseLocalizedAmountOrZero(String raw) {
  final normalized = toEnglishDigits(raw)
      .replaceAll(',', '')
      .replaceAll(kCurrencySymbol, '')
      .trim();
  if (normalized.isEmpty) return 0;
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite || value < 0) return 0;
  return value;
}

String formatCurrency(
  double amount, {
  required bool useBanglaDigits,
  bool includeSymbol = true,
  bool showDecimals = false,
}) {
  final isNegative = amount < 0;
  final absVal = amount.abs();
  final formatter = NumberFormat(showDecimals ? '#,##,##0.00' : '#,##,##0', 'en_IN');
  final formatted = formatter.format(absVal);
  final digits = useBanglaDigits ? toBanglaDigits(formatted) : formatted;
  final prefix = isNegative ? '-' : '';
  return includeSymbol ? '$prefix$kCurrencySymbol$digits' : '$prefix$digits';
}

String formatShortDate(DateTime date, {required bool useBanglaDigits}) {
  final raw = DateFormat('dd/MM/yyyy').format(date);
  return useBanglaDigits ? toBanglaDigits(raw) : raw;
}

String formatMonthYear(DateTime date, {required bool useBanglaDigits}) {
  const bnMonths = [
    'জানুয়ারি',
    'ফেব্রুয়ারি',
    'মার্চ',
    'এপ্রিল',
    'মে',
    'জুন',
    'জুলাই',
    'আগস্ট',
    'সেপ্টেম্বর',
    'অক্টোবর',
    'নভেম্বর',
    'ডিসেম্বর',
  ];
  final monthName = bnMonths[date.month - 1];
  final year = useBanglaDigits ? toBanglaDigits('${date.year}') : '${date.year}';
  return '$monthName $year';
}

String escapeCsvField(String value) {
  final needsQuotes = value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

IconData categoryIcon(String category) {
  switch (category) {
    case 'বাজার':
      return Icons.shopping_basket_rounded;
    case 'খাবার':
      return Icons.restaurant_rounded;
    case 'যাতায়াত':
      return Icons.directions_bus_rounded;
    case 'বাড়ি ভাড়া':
      return Icons.home_rounded;
    case 'বিদ্যুৎ ও বিল':
      return Icons.bolt_rounded;
    case 'চিকিৎসা':
      return Icons.local_hospital_rounded;
    case 'শিক্ষা':
      return Icons.school_rounded;
    case 'দোকান খরচ':
      return Icons.storefront_rounded;
    case 'বেতন':
      return Icons.payments_rounded;
    case 'ব্যবসা':
      return Icons.business_center_rounded;
    case 'বিক্রয়':
      return Icons.point_of_sale_rounded;
    case 'বকেয়া আদায়':
      return Icons.account_balance_wallet_rounded;
    case 'উপহার / অনুদান':
      return Icons.card_giftcard_rounded;
    default:
      return Icons.category_rounded;
  }
}
