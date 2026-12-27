import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/services/notification_service.dart';
import '../core/services/preferences_service.dart';

/// Overridden in `main()` once `SharedPreferences.getInstance()` completes.
final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  throw UnimplementedError('preferencesServiceProvider must be overridden.');
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return InAppNotificationService();
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(preferencesServiceProvider).themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(preferencesServiceProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class CurrencyNotifier extends Notifier<String> {
  @override
  String build() => ref.read(preferencesServiceProvider).currencyCode;

  Future<void> setCurrency(String code) async {
    final normalized = AppConstants.currencyByCode(code).code;
    state = normalized;
    await ref.read(preferencesServiceProvider).setCurrencyCode(normalized);
  }
}

final currencyCodeProvider = NotifierProvider<CurrencyNotifier, String>(
  CurrencyNotifier.new,
);

class NotificationPrefsNotifier extends Notifier<({bool enabled, double threshold, bool monthlySummary})> {
  @override
  ({bool enabled, double threshold, bool monthlySummary}) build() {
    final prefs = ref.read(preferencesServiceProvider);
    return (
      enabled: prefs.notificationsEnabled,
      threshold: prefs.budgetWarningThreshold,
      monthlySummary: prefs.monthlySummaryReminder,
    );
  }

  Future<void> setEnabled(bool value) async {
    state = (
      enabled: value,
      threshold: state.threshold,
      monthlySummary: state.monthlySummary,
    );
    await ref.read(preferencesServiceProvider).setNotificationsEnabled(value);
  }

  Future<void> setThreshold(double value) async {
    final clamped = value.clamp(0.5, 1.0);
    state = (
      enabled: state.enabled,
      threshold: clamped,
      monthlySummary: state.monthlySummary,
    );
    await ref.read(preferencesServiceProvider).setBudgetWarningThreshold(clamped);
  }

  Future<void> setMonthlySummary(bool value) async {
    state = (
      enabled: state.enabled,
      threshold: state.threshold,
      monthlySummary: value,
    );
    await ref.read(preferencesServiceProvider).setMonthlySummaryReminder(value);
  }
}

final notificationPrefsProvider = NotifierProvider<
    NotificationPrefsNotifier,
    ({bool enabled, double threshold, bool monthlySummary})>(
  NotificationPrefsNotifier.new,
);
