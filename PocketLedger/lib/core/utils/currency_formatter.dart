import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

/// Formats numeric values using the user's selected currency (default BDT ৳).
class CurrencyFormatter {
  CurrencyFormatter._();

  static String format(
    double amount, {
    String currencyCode = AppConstants.defaultCurrencyCode,
    bool showSign = false,
    bool compact = false,
  }) {
    final currency = AppConstants.currencyByCode(currencyCode);
    final absValue = amount.abs();
    final isNegative = amount < 0;
    final sign = isNegative
        ? '-'
        : (showSign && absValue > 0 ? '+' : '');

    if (compact) {
      if (absValue >= 10000000) {
        return '$sign${currency.symbol}${(absValue / 10000000).toStringAsFixed(1)}Cr';
      }
      if (absValue >= 100000) {
        return '$sign${currency.symbol}${(absValue / 100000).toStringAsFixed(1)}L';
      }
      if (absValue >= 1000) {
        return '$sign${currency.symbol}${(absValue / 1000).toStringAsFixed(1)}k';
      }
      return '$sign${currency.symbol}${absValue.toStringAsFixed(0)}';
    }

    final decimalDigits = currency.code == 'JPY' ? 0 : (absValue % 1 == 0 ? 0 : 2);
    final formatter = NumberFormat.currency(
      locale: currency.code == 'BDT' ? 'en_IN' : 'en_US',
      symbol: currency.symbol,
      decimalDigits: decimalDigits,
    );
    return '$sign${formatter.format(absValue)}';
  }

  static String symbol(String currencyCode) =>
      AppConstants.currencyByCode(currencyCode).symbol;
}
