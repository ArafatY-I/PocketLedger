import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final themeMode = ref.watch(themeModeProvider);
    final currencyCode = ref.watch(currencyCodeProvider);
    final notifPrefs = ref.watch(notificationPrefsProvider);
    final profile = ref.watch(userProfileProvider).value;

    Future<void> syncProfile({
      ThemeMode? nextTheme,
      String? nextCurrency,
      bool? nextNotifEnabled,
      double? nextThreshold,
    }) async {
      if (profile == null) return;
      await ref.read(financeRepositoryProvider).updateUserProfile(
            profile.copyWith(
              themeMode: nextTheme,
              currencyCode: nextCurrency,
              notificationsEnabled: nextNotifEnabled,
              budgetWarningThreshold: nextThreshold,
            ),
          );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              Text('Appearance', style: theme.textTheme.titleSmall?.copyWith(
                color: fin.subtleText,
              )),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Theme Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_outlined, size: 18),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_outlined, size: 18),
                            ),
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                              icon: Icon(Icons.brightness_auto_outlined, size: 18),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (selection) async {
                            final next = selection.first;
                            await ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(next);
                            await syncProfile(nextTheme: next);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text('Regional Preferences', style: theme.textTheme.titleSmall?.copyWith(
                color: fin.subtleText,
              )),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<String>(
                    initialValue: currencyCode,
                    decoration: const InputDecoration(
                      labelText: 'Display Currency',
                      prefixIcon: Icon(Icons.currency_exchange_rounded),
                      helperText: 'Applies to all dashboards, budgets, and reports.',
                    ),
                    items: [
                      for (final c in AppConstants.supportedCurrencies)
                        DropdownMenuItem(
                          value: c.code,
                          child: Text('${c.symbol}  ${c.code} — ${c.name}'),
                        ),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      await ref
                          .read(currencyCodeProvider.notifier)
                          .setCurrency(value);
                      await syncProfile(nextCurrency: value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text('Notifications & Alerts', style: theme.textTheme.titleSmall?.copyWith(
                color: fin.subtleText,
              )),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: notifPrefs.enabled,
                      onChanged: (val) async {
                        await ref
                            .read(notificationPrefsProvider.notifier)
                            .setEnabled(val);
                        await syncProfile(nextNotifEnabled: val);
                      },
                      title: const Text('In-app Budget Alerts'),
                      subtitle: const Text(
                        'Highlight budgets approaching or exceeding limits',
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text('Default Warning Threshold'),
                              ),
                              Text(
                                '${(notifPrefs.threshold * 100).round()}%',
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                          Slider(
                            value: notifPrefs.threshold,
                            min: 0.5,
                            max: 1.0,
                            divisions: 10,
                            onChanged: notifPrefs.enabled
                                ? (val) async {
                                    await ref
                                        .read(notificationPrefsProvider.notifier)
                                        .setThreshold(val);
                                    await syncProfile(nextThreshold: val);
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: notifPrefs.monthlySummary,
                      onChanged: (val) => ref
                          .read(notificationPrefsProvider.notifier)
                          .setMonthlySummary(val),
                      title: const Text('Monthly Summary Preference'),
                      subtitle: const Text(
                        'Push notifications are optional and not enabled yet (requires FCM setup).',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConstants.appTagline,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: fin.subtleText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Version ${AppConstants.appVersion}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: fin.subtleText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
