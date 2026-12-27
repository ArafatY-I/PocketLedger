import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Persists non-sensitive UI preferences locally using SharedPreferences.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _themeModeKey = 'theme_mode';
  static const _currencyKey = 'currency_code';
  static const _notificationsEnabledKey = 'notifications_enabled';
  static const _budgetThresholdKey = 'budget_warning_threshold';
  static const _monthlySummaryKey = 'monthly_summary_reminder';

  ThemeMode get themeMode {
    final value = _prefs.getString(_themeModeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  String get currencyCode =>
      _prefs.getString(_currencyKey) ?? AppConstants.defaultCurrencyCode;

  Future<void> setCurrencyCode(String code) async {
    await _prefs.setString(_currencyKey, code.toUpperCase());
  }

  bool get notificationsEnabled =>
      _prefs.getBool(_notificationsEnabledKey) ?? true;

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _prefs.setBool(_notificationsEnabledKey, enabled);
  }

  double get budgetWarningThreshold =>
      _prefs.getDouble(_budgetThresholdKey) ?? 0.8;

  Future<void> setBudgetWarningThreshold(double threshold) async {
    await _prefs.setDouble(_budgetThresholdKey, threshold.clamp(0.5, 1.0));
  }

  bool get monthlySummaryReminder =>
      _prefs.getBool(_monthlySummaryKey) ?? true;

  Future<void> setMonthlySummaryReminder(bool enabled) async {
    await _prefs.setBool(_monthlySummaryKey, enabled);
  }
}
