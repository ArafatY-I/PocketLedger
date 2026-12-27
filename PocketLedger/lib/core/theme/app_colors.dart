import 'package:material_ui/material_ui.dart';

/// Semantic color palette for PocketLedger light and dark themes.
class AppColors {
  AppColors._();

  // Brand colors — Deep Emerald & Teal
  static const Color primary = Color(0xFF047857);
  static const Color primaryDark = Color(0xFF065F46);
  static const Color primaryDeep = Color(0xFF064E3B);
  static const Color primaryLight = Color(0xFF10B981);
  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryLight = Color(0xFF2DD4BF);

  // Light surfaces
  static const Color lightBackground = Color(0xFFF3F6F4);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEAF0ED);
  static const Color lightBorder = Color(0xFFDDE5E0);
  static const Color lightTextPrimary = Color(0xFF0F1F1A);
  static const Color lightTextSecondary = Color(0xFF566B64);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0D1412);
  static const Color darkSurface = Color(0xFF151F1C);
  static const Color darkSurfaceVariant = Color(0xFF1E2B27);
  static const Color darkBorder = Color(0xFF2A3A35);
  static const Color darkTextPrimary = Color(0xFFEDF5F2);
  static const Color darkTextSecondary = Color(0xFF9CB2AA);

  // Semantic financial colors
  static const Color incomeLight = Color(0xFF059669);
  static const Color incomeDark = Color(0xFF34D399);
  static const Color expenseLight = Color(0xFFDC2626);
  static const Color expenseDark = Color(0xFFF87171);
  static const Color warningLight = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color savingsLight = Color(0xFF0D9488);
  static const Color savingsDark = Color(0xFF2DD4BF);

  // Preset palette for custom categories
  static const List<int> categoryColors = [
    0xFF047857,
    0xFF0D9488,
    0xFF0284C7,
    0xFF2563EB,
    0xFF4F46E5,
    0xFF7C3AED,
    0xFF9333EA,
    0xFFDB2777,
    0xFFDC2626,
    0xFFEA580C,
    0xFFD97706,
    0xFF64748B,
  ];
}

/// Custom theme extension exposing financial semantic colors in light/dark mode.
@immutable
class FinancialColors extends ThemeExtension<FinancialColors> {
  const FinancialColors({
    required this.income,
    required this.expense,
    required this.warning,
    required this.savings,
    required this.cardBorder,
    required this.subtleText,
    required this.heroGradientStart,
    required this.heroGradientEnd,
  });

  final Color income;
  final Color expense;
  final Color warning;
  final Color savings;
  final Color cardBorder;
  final Color subtleText;
  final Color heroGradientStart;
  final Color heroGradientEnd;

  static const light = FinancialColors(
    income: AppColors.incomeLight,
    expense: AppColors.expenseLight,
    warning: AppColors.warningLight,
    savings: AppColors.savingsLight,
    cardBorder: AppColors.lightBorder,
    subtleText: AppColors.lightTextSecondary,
    heroGradientStart: Color(0xFF064E3B),
    heroGradientEnd: Color(0xFF0D9488),
  );

  static const dark = FinancialColors(
    income: AppColors.incomeDark,
    expense: AppColors.expenseDark,
    warning: AppColors.warningDark,
    savings: AppColors.savingsDark,
    cardBorder: AppColors.darkBorder,
    subtleText: AppColors.darkTextSecondary,
    heroGradientStart: Color(0xFF064E3B),
    heroGradientEnd: Color(0xFF115E59),
  );

  @override
  FinancialColors copyWith({
    Color? income,
    Color? expense,
    Color? warning,
    Color? savings,
    Color? cardBorder,
    Color? subtleText,
    Color? heroGradientStart,
    Color? heroGradientEnd,
  }) {
    return FinancialColors(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warning: warning ?? this.warning,
      savings: savings ?? this.savings,
      cardBorder: cardBorder ?? this.cardBorder,
      subtleText: subtleText ?? this.subtleText,
      heroGradientStart: heroGradientStart ?? this.heroGradientStart,
      heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
    );
  }

  @override
  FinancialColors lerp(ThemeExtension<FinancialColors>? other, double t) {
    if (other is! FinancialColors) return this;
    return FinancialColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      savings: Color.lerp(savings, other.savings, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      heroGradientStart: Color.lerp(
        heroGradientStart,
        other.heroGradientStart,
        t,
      )!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
    );
  }
}

extension FinancialThemeX on BuildContext {
  FinancialColors get finColors =>
      Theme.of(this).extension<FinancialColors>() ?? FinancialColors.light;
}
