import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/csv_exporter.dart';
import '../../core/utils/date_utils.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../repositories/auth_repository.dart';
import '../../widgets/offline_banner.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final authUser = ref.watch(authStateProvider).value;
    final profile = ref.watch(userProfileProvider).value;
    final currencyCode = ref.watch(currencyCodeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final txCount = ref.watch(transactionsProvider).value?.length ?? 0;
    final goalCount = ref.watch(savingsGoalsProvider).value?.length ?? 0;

    final displayName = profile?.displayName.isNotEmpty == true
        ? profile!.displayName
        : (authUser?.displayName?.isNotEmpty == true
            ? authUser!.displayName!
            : 'PocketLedger User');
    final email = profile?.email ?? authUser?.email ?? '';
    final createdAt = profile?.createdAt ?? authUser?.metadata.creationTime;
    final initials = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Profile header card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          initials.isEmpty ? 'PL' : initials,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(displayName, style: theme.textTheme.titleLarge),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                            if (createdAt != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Member since ${AppDateUtils.formatShort(createdAt)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: fin.subtleText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit display name',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            _editDisplayName(context, ref, displayName),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Quick summary pills
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              '$txCount',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            Text(
                              'Transactions',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              '$goalCount',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: fin.savings,
                              ),
                            ),
                            Text(
                              'Savings Goals',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Text(
                              AppConstants.currencyByCode(currencyCode).symbol,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: fin.income,
                              ),
                            ),
                            Text(
                              currencyCode,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Menu items
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.savings_outlined),
                      title: const Text('Savings Goals'),
                      subtitle: const Text('Track personal saving targets'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/savings'),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.category_outlined),
                      title: const Text('Manage Categories'),
                      subtitle: const Text('Add, edit, or remove categories'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/categories'),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Export Transactions (CSV)'),
                      subtitle: const Text('Choose a date range to download'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _exportCsvFlow(context, ref, currencyCode),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Preferences & Settings'),
                      subtitle: Text(
                        'Currency: $currencyCode • Theme: ${themeMode.name}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/settings'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: const Text('Privacy & Security'),
                      subtitle: const Text(
                        'How your financial records are protected',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showPrivacyDialog(context),
                    ),
                    const Divider(indent: 56),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('About ${AppConstants.appName}'),
                      subtitle: const Text(AppConstants.appTagline),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showAboutDialog(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Sign out?',
                    message:
                        'You can sign back in anytime to access your synced PocketLedger data.',
                    confirmLabel: 'Sign Out',
                    destructive: false,
                  );
                  if (!ok) return;
                  await ref.read(authRepositoryProvider).signOut();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out'),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                onPressed: () => _deleteAccountFlow(context, ref),
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Delete Account & Data'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editDisplayName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final ctrl = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit display name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Display name',
              counterText: '',
            ),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Enter at least 2 characters.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newName = ctrl.text.trim();
              final profile = ref.read(userProfileProvider).value;
              await ref.read(authRepositoryProvider).updateDisplayName(newName);
              if (profile != null) {
                await ref
                    .read(financeRepositoryProvider)
                    .updateUserProfile(profile.copyWith(displayName: newName));
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _exportCsvFlow(
    BuildContext context,
    WidgetRef ref,
    String currencyCode,
  ) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      helpText: 'Select date range to export',
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: DateTimeRange(
        start: AppDateUtils.startOfMonth(now),
        end: AppDateUtils.endOfMonth(now),
      ),
    );
    if (picked == null || !context.mounted) return;

    final allTx = ref.read(transactionsProvider).value ?? const [];
    final selected = allTx
        .where(
          (t) => AppDateUtils.isInRange(t.date, picked.start, picked.end),
        )
        .toList();

    try {
      final result = await CsvExporter.exportTransactions(
        transactions: selected,
        startDate: picked.start,
        endDate: picked.end,
        currencyCode: currencyCode,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy & Security'),
        content: const SingleChildScrollView(
          child: Text(
            '• Your password is managed securely by Firebase Authentication and never stored in PocketLedger.\n\n'
            '• All transactions, budgets, categories, and savings goals are isolated under your private user path (`users/{uid}`) and protected by Firestore Security Rules.\n\n'
            '• Unauthenticated requests and cross-user access attempts are denied at the database level.\n\n'
            '• Exporting CSV creates a local copy without deleting your cloud records.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppConstants.appName),
        content: const Text(
          '${AppConstants.appTagline}\n\n'
          'Version ${AppConstants.appVersion}\n\n'
          'Built with Flutter, Material 3, Riverpod, GoRouter, fl_chart, and Firebase.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccountFlow(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Permanently delete account?',
      message:
          'This will permanently erase ALL of your PocketLedger records from Cloud Firestore:\n'
          '• Profile settings\n'
          '• All transactions\n'
          '• All custom categories\n'
          '• All monthly budgets\n'
          '• All savings goals\n\n'
          'This action cannot be undone. Consider exporting your transactions to CSV first.',
      confirmLabel: 'Continue',
    );
    if (!confirmed || !context.mounted) return;

    final passwordCtrl = TextEditingController();
    String? error;
    bool deleting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Confirm your password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter your password to permanently delete your account and cloud data.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      final pw = passwordCtrl.text;
                      if (pw.length < 6) {
                        setState(() => error = 'Enter your current password.');
                        return;
                      }
                      setState(() {
                        deleting = true;
                        error = null;
                      });
                      try {
                        final uid = ref.read(currentUidProvider);
                        if (uid != null) {
                          await ref
                              .read(financeRepositoryProvider)
                              .deleteAllUserData(uid);
                        }
                        await ref
                            .read(authRepositoryProvider)
                            .reauthenticateAndDelete(password: pw);
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          context.go('/login');
                        }
                      } on AuthFailure catch (e) {
                        setState(() {
                          error = e.message;
                          deleting = false;
                        });
                      } catch (e) {
                        setState(() {
                          error = 'Deletion failed: $e';
                          deleting = false;
                        });
                      }
                    },
              child: deleting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Delete Forever'),
            ),
          ],
        ),
      ),
    );
    passwordCtrl.dispose();
  }
}
