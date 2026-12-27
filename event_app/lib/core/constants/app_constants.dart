/// Supported currencies and application-wide constants for PocketLedger.
class AppConstants {
  AppConstants._();

  static const String appName = 'PocketLedger';
  static const String appTagline = 'Personal finance management made simple.';
  static const String appVersion = '1.0.0';

  static const String defaultCurrencyCode = 'BDT';
  static const double maxAmount = 1000000000000; // 1 trillion safety cap

  static const List<CurrencyOption> supportedCurrencies = [
    CurrencyOption(code: 'BDT', symbol: '৳', name: 'Bangladeshi Taka'),
    CurrencyOption(code: 'USD', symbol: '\$', name: 'US Dollar'),
    CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
    CurrencyOption(code: 'GBP', symbol: '£', name: 'British Pound'),
    CurrencyOption(code: 'INR', symbol: '₹', name: 'Indian Rupee'),
    CurrencyOption(code: 'CAD', symbol: 'C\$', name: 'Canadian Dollar'),
    CurrencyOption(code: 'AUD', symbol: 'A\$', name: 'Australian Dollar'),
    CurrencyOption(code: 'JPY', symbol: '¥', name: 'Japanese Yen'),
  ];

  static const List<String> paymentMethods = [
    'Cash',
    'Bank Transfer',
    'bKash',
    'Nagad',
    'Rocket',
    'Debit Card',
    'Credit Card',
    'Other',
  ];

  static CurrencyOption currencyByCode(String code) {
    final upper = code.toUpperCase();
    return supportedCurrencies.firstWhere(
      (c) => c.code == upper,
      orElse: () => supportedCurrencies.first,
    );
  }
}

class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;
}

/// Firestore collection names scoped under `users/{uid}`.
class FirestorePaths {
  FirestorePaths._();

  static const String users = 'users';
  static const String transactions = 'transactions';
  static const String categories = 'categories';
  static const String budgets = 'budgets';
  static const String savingsGoals = 'savings_goals';
}

/// Breakpoints for responsive layouts.
class AppBreakpoints {
  AppBreakpoints._();

  static const double tablet = 720;
  static const double desktop = 1080;
}
