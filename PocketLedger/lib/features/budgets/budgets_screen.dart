import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../models/budget_model.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/offline_banner.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final monthKey = ref.watch(selectedBudgetMonthProvider);
    final monthDate = AppDateUtils.monthFromKey(monthKey);
    final budgetsAsync = ref.watch(budgetsProvider);
    final progressList = ref.watch(budgetProgressProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in categories) c.id: c};

    final totalLimit =
        progressList.fold<double>(0, (s, p) => s + p.budget.limitAmount);
    final totalSpent = progressList.fold<double>(0, (s, p) => s + p.spent);
    final totalRemaining = totalLimit - totalSpent;
    final overallRatio =
        totalLimit <= 0 ? 0.0 : (totalSpent / totalLimit).clamp(0.0, 1.0);
    final exceededCount =
        progressList.where((p) => p.status == BudgetStatus.exceeded).length;
    final approachingCount =
        progressList.where((p) => p.status == BudgetStatus.approaching).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Budgets'),
            Text(
              AppDateUtils.formatMonthYear(monthDate),
              style: theme.textTheme.bodySmall?.copyWith(color: fin.subtleText),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () =>
                ref.read(selectedBudgetMonthProvider.notifier).shiftMonth(-1),
          ),
          IconButton(
            tooltip: 'Current month',
            icon: const Icon(Icons.today_rounded),
            onPressed: () => ref
                .read(selectedBudgetMonthProvider.notifier)
                .setMonthKey(AppDateUtils.toMonthKey(DateTime.now())),
          ),
          IconButton(
            tooltip: 'Next month',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () =>
                ref.read(selectedBudgetMonthProvider.notifier).shiftMonth(1),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBudgetSheet(
          context,
          ref,
          monthKey: monthKey,
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Budget'),
      ),
      body: budgetsAsync.when(
        loading: () => const LoadingView(message: 'Loading budgets...'),
        error: (err, _) => ErrorStateView(
          message: 'Could not load budgets: $err',
          onRetry: () => ref.invalidate(budgetsSyncProvider),
        ),
        data: (_) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  if (progressList.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Monthly Budget Overview',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                if (exceededCount > 0)
                                  _StatusBadge(
                                    label: '$exceededCount over limit',
                                    color: fin.expense,
                                  )
                                else if (approachingCount > 0)
                                  _StatusBadge(
                                    label: '$approachingCount near limit',
                                    color: fin.warning,
                                  )
                                else
                                  _StatusBadge(
                                    label: 'On track',
                                    color: fin.income,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _BudgetMetric(
                                    label: 'Total Budget',
                                    amount: totalLimit,
                                    currencyCode: currencyCode,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                Expanded(
                                  child: _BudgetMetric(
                                    label: 'Spent',
                                    amount: totalSpent,
                                    currencyCode: currencyCode,
                                    color: totalSpent > totalLimit
                                        ? fin.expense
                                        : fin.warning,
                                  ),
                                ),
                                Expanded(
                                  child: _BudgetMetric(
                                    label: totalRemaining >= 0
                                        ? 'Remaining'
                                        : 'Exceeded by',
                                    amount: totalRemaining.abs(),
                                    currencyCode: currencyCode,
                                    color: totalRemaining >= 0
                                        ? fin.income
                                        : fin.expense,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: overallRatio,
                                minHeight: 10,
                                backgroundColor:
                                    fin.cardBorder.withValues(alpha: 0.6),
                                color: totalSpent > totalLimit
                                    ? fin.expense
                                    : (overallRatio >= 0.8
                                        ? fin.warning
                                        : fin.income),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${((totalLimit <= 0 ? 0 : totalSpent / totalLimit) * 100).toStringAsFixed(1)}% of total monthly budget used',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (progressList.isEmpty)
                    Card(
                      child: EmptyStateView(
                        icon: Icons.pie_chart_outline_rounded,
                        title: 'No budgets for ${AppDateUtils.formatMonthYear(monthDate)}',
                        message:
                            'Set monthly spending limits per category (for example Food: ৳5,000) to get overspending alerts.',
                        actionLabel: 'Create Budget',
                        onAction: () => _openBudgetSheet(
                          context,
                          ref,
                          monthKey: monthKey,
                        ),
                      ),
                    )
                  else
                    for (final item in progressList) ...[
                      _BudgetCard(
                        progress: item,
                        category: catMap[item.budget.categoryId],
                        currencyCode: currencyCode,
                        onEdit: () => _openBudgetSheet(
                          context,
                          ref,
                          monthKey: monthKey,
                          existing: item.budget,
                        ),
                        onDelete: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Delete budget?',
                            message:
                                'Remove the ${item.budget.categoryName} budget for ${AppDateUtils.formatMonthYear(monthDate)}?',
                          );
                          if (!ok) return;
                          final uid = ref.read(currentUidProvider);
                          if (uid == null) return;
                          await ref
                              .read(financeRepositoryProvider)
                              .deleteBudget(
                                uid: uid,
                                budgetId: item.budget.id,
                              );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openBudgetSheet(
    BuildContext context,
    WidgetRef ref, {
    required String monthKey,
    BudgetModel? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: _BudgetFormSheet(
          monthKey: monthKey,
          existing: existing,
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.progress,
    required this.currencyCode,
    required this.onEdit,
    required this.onDelete,
    this.category,
  });

  final BudgetProgress progress;
  final CategoryModel? category;
  final String currencyCode;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final budget = progress.budget;
    final catColor =
        category != null ? Color(category!.colorValue) : theme.colorScheme.primary;
    final statusColor = switch (progress.status) {
      BudgetStatus.exceeded => fin.expense,
      BudgetStatus.approaching => fin.warning,
      BudgetStatus.healthy => fin.income,
    };
    final statusLabel = switch (progress.status) {
      BudgetStatus.exceeded => 'Exceeded',
      BudgetStatus.approaching => 'Approaching limit',
      BudgetStatus.healthy => 'On track',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    category != null
                        ? CategoryIcons.byKey(category!.iconKey)
                        : Icons.pie_chart_rounded,
                    color: catColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.categoryName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      _StatusBadge(label: statusLabel, color: statusColor),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit budget',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Delete budget',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress.clampedRatio,
                minHeight: 10,
                backgroundColor: fin.cardBorder.withValues(alpha: 0.6),
                color: statusColor,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Spent ${CurrencyFormatter.format(progress.spent, currencyCode: currencyCode)} of ${CurrencyFormatter.format(budget.limitAmount, currencyCode: currencyCode)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: fin.subtleText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  '${progress.percentage.toStringAsFixed(0)}%',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: statusColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              progress.remaining >= 0
                  ? '${CurrencyFormatter.format(progress.remaining, currencyCode: currencyCode)} remaining'
                  : 'Over budget by ${CurrencyFormatter.format(progress.remaining.abs(), currencyCode: currencyCode)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: progress.remaining >= 0 ? fin.income : fin.expense,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormSheet extends ConsumerStatefulWidget {
  const _BudgetFormSheet({
    required this.monthKey,
    this.existing,
  });

  final String monthKey;
  final BudgetModel? existing;

  @override
  ConsumerState<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<_BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;
  String? _selectedCategoryId;
  double _warningThreshold = 0.8;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _selectedCategoryId = ex?.categoryId;
    _warningThreshold =
        ex?.warningThreshold ?? ref.read(notificationPrefsProvider).threshold;
    _limitController = TextEditingController(
      text: ex != null ? ex.limitAmount.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _save(List<CategoryModel> categories) async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;

    final category = categories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => categories.first,
    );
    final limit = double.tryParse(_limitController.text.trim()) ?? 0;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(financeRepositoryProvider).saveBudget(
            uid: uid,
            existingId: widget.existing?.id,
            existingCreatedAt: widget.existing?.createdAt,
            category: category,
            monthKey: widget.monthKey,
            limitAmount: limit,
            warningThreshold: _warningThreshold,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Failed to save budget. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyCode = ref.watch(currencyCodeProvider);
    final expenseCategories = (ref.watch(categoriesProvider).value ?? const [])
        .where((c) => c.type == TransactionType.expense)
        .toList();

    if (expenseCategories.isNotEmpty &&
        (_selectedCategoryId == null ||
            !expenseCategories.any((c) => c.id == _selectedCategoryId))) {
      _selectedCategoryId = expenseCategories.first.id;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'New Monthly Budget' : 'Edit Budget',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              AppDateUtils.formatMonthYear(
                AppDateUtils.monthFromKey(widget.monthKey),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.finColors.subtleText,
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            if (expenseCategories.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                decoration: const InputDecoration(
                  labelText: 'Expense category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  for (final cat in expenseCategories)
                    DropdownMenuItem(
                      value: cat.id,
                      child: Row(
                        children: [
                          Icon(
                            CategoryIcons.byKey(cat.iconKey),
                            size: 18,
                            color: Color(cat.colorValue),
                          ),
                          const SizedBox(width: 10),
                          Text(cat.name),
                        ],
                      ),
                    ),
                ],
                onChanged: widget.existing != null
                    ? null
                    : (v) => setState(() => _selectedCategoryId = v),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _limitController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: 'Monthly spending limit',
                prefixText: '${CurrencyFormatter.symbol(currencyCode)} ',
                hintText: '5000',
              ),
              validator: (v) {
                final val = double.tryParse((v ?? '').trim());
                if (val == null || val <= 0) {
                  return 'Enter a limit greater than 0.';
                }
                if (val > AppConstants.maxAmount) {
                  return 'Limit exceeds allowed maximum.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Warning threshold')),
                Text(
                  '${(_warningThreshold * 100).round()}%',
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            Slider(
              value: _warningThreshold,
              min: 0.5,
              max: 1.0,
              divisions: 10,
              label: '${(_warningThreshold * 100).round()}%',
              onChanged: (v) => setState(() => _warningThreshold = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: (_saving || expenseCategories.isEmpty)
                        ? null
                        : () => _save(expenseCategories),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.existing == null ? 'Save Budget' : 'Update'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetMetric extends StatelessWidget {
  const _BudgetMetric({
    required this.label,
    required this.amount,
    required this.currencyCode,
    required this.color,
  });

  final String label;
  final double amount;
  final String currencyCode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.finColors.subtleText,
          ),
        ),
        const SizedBox(height: 2),
        AmountText(
          amount,
          currencyCode: currencyCode,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
