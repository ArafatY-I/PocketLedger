import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../models/budget_model.dart';
import '../../models/savings_goal_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_tile.dart';
import '../transactions/transaction_detail_sheet.dart';
import '../transactions/transaction_form_sheet.dart';
import 'widgets/finance_charts.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final userProfile = ref.watch(userProfileProvider).value;
    final authUser = ref.watch(authStateProvider).value;
    final range = ref.watch(dashboardDateRangeProvider);
    final summary = ref.watch(dashboardSummaryProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in categories) c.id: c};
    final budgets = ref.watch(currentMonthBudgetProgressProvider);
    final goals = ref.watch(savingsGoalsProvider).value ?? const [];

    final firstName = (userProfile?.displayName.isNotEmpty == true
            ? userProfile!.displayName
            : (authUser?.displayName ?? 'there'))
        .split(' ')
        .first;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello, $firstName',
              style: theme.textTheme.titleLarge,
            ),
            Text(
              AppDateUtils.formatRange(range.start, range.end),
              style: theme.textTheme.bodySmall?.copyWith(color: fin.subtleText),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () =>
                ref.read(dashboardDateRangeProvider.notifier).shiftMonth(-1),
          ),
          IconButton(
            tooltip: 'Pick date range',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(now.year + 5),
                initialDateRange: range,
              );
              if (picked != null) {
                ref.read(dashboardDateRangeProvider.notifier).setRange(picked);
              }
            },
          ),
          IconButton(
            tooltip: 'Next month',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () =>
                ref.read(dashboardDateRangeProvider.notifier).shiftMonth(1),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: txAsync.when(
        loading: () => const LoadingView(message: 'Loading your dashboard...'),
        error: (err, _) => ErrorStateView(
          message: 'Unable to load dashboard data: $err',
          onRetry: () => ref.invalidate(transactionsSyncProvider),
        ),
        data: (allTx) {
          final recentTx = allTx.take(6).toList();
          final width = MediaQuery.sizeOf(context).width;
          final isWide = width >= 960;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(transactionsSyncProvider);
              ref.invalidate(budgetsSyncProvider);
              ref.invalidate(savingsGoalsSyncProvider);
            },
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1220),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    // Hero balance card + overview metrics
                    _HeroBalanceCard(
                      totalBalance: summary.allTimeBalance,
                      income: summary.totalIncome,
                      expense: summary.totalExpense,
                      savings: summary.netSavings,
                      currencyCode: currencyCode,
                      rangeLabel:
                          AppDateUtils.formatRange(range.start, range.end),
                    ),
                    const SizedBox(height: 16),

                    // Quick actions
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () => showTransactionFormSheet(
                            context,
                            initialType: TransactionType.income,
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded,
                              size: 18),
                          label: const Text('Add Income'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => showTransactionFormSheet(
                            context,
                            initialType: TransactionType.expense,
                          ),
                          icon: const Icon(Icons.remove_circle_outline_rounded,
                              size: 18),
                          label: const Text('Add Expense'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.go('/transactions'),
                          icon: const Icon(Icons.receipt_long_outlined,
                              size: 18),
                          label: const Text('View All Transactions'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Summary cards row
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 780 ? 3 : 1;
                        final spacing = 12.0;
                        final itemWidth = cols == 1
                            ? constraints.maxWidth
                            : (constraints.maxWidth - spacing * (cols - 1)) /
                                cols;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            SizedBox(
                              width: itemWidth,
                              child: SummaryCard(
                                label: 'Total Income',
                                icon: Icons.south_west_rounded,
                                accentColor: fin.income,
                                subtitle: '${summary.transactionCount} records in range',
                                valueWidget: AmountText(
                                  summary.totalIncome,
                                  currencyCode: currencyCode,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    color: fin.income,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: SummaryCard(
                                label: 'Total Expenses',
                                icon: Icons.north_east_rounded,
                                accentColor: fin.expense,
                                subtitle: 'Selected period spend',
                                valueWidget: AmountText(
                                  summary.totalExpense,
                                  currencyCode: currencyCode,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    color: fin.expense,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: SummaryCard(
                                label: 'Net Savings',
                                icon: Icons.savings_outlined,
                                accentColor: fin.savings,
                                subtitle: summary.totalIncome > 0
                                    ? '${((summary.netSavings / summary.totalIncome) * 100).toStringAsFixed(0)}% savings rate'
                                    : 'Income minus expenses',
                                valueWidget: AmountText(
                                  summary.netSavings,
                                  currencyCode: currencyCode,
                                  showSign: true,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    color: summary.netSavings >= 0
                                        ? fin.savings
                                        : fin.expense,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Charts grid
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _ChartCard(
                              title: 'Income vs Expenses',
                              subtitle: 'Last 6 months overview',
                              child: IncomeExpenseBarChart(
                                points: summary.monthlySeries,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: _ChartCard(
                              title: 'Spending Breakdown',
                              subtitle: AppDateUtils.formatRange(
                                range.start,
                                range.end,
                              ),
                              child: CategoryPieChart(
                                categories: summary.expenseByCategory,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _ChartCard(
                        title: 'Income vs Expenses',
                        subtitle: 'Last 6 months overview',
                        child: IncomeExpenseBarChart(
                          points: summary.monthlySeries,
                          currencyCode: currencyCode,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ChartCard(
                        title: 'Spending Breakdown',
                        subtitle: AppDateUtils.formatRange(
                          range.start,
                          range.end,
                        ),
                        child: CategoryPieChart(
                          categories: summary.expenseByCategory,
                          currencyCode: currencyCode,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _ChartCard(
                              title: 'Monthly Spending Trend',
                              subtitle: 'Expenses over recent months',
                              child: SpendingTrendChart(
                                points: summary.monthlySeries,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ChartCard(
                              title: 'Savings Trend',
                              subtitle: 'Monthly net savings trajectory',
                              child: SavingsTrendChart(
                                points: summary.monthlySeries,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _ChartCard(
                        title: 'Monthly Spending Trend',
                        subtitle: 'Expenses over recent months',
                        child: SpendingTrendChart(
                          points: summary.monthlySeries,
                          currencyCode: currencyCode,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ChartCard(
                        title: 'Savings Trend',
                        subtitle: 'Monthly net savings trajectory',
                        child: SavingsTrendChart(
                          points: summary.monthlySeries,
                          currencyCode: currencyCode,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Budget progress & Savings goals preview
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _BudgetsPreviewCard(
                              budgets: budgets,
                              currencyCode: currencyCode,
                              onManage: () => context.go('/budgets'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _GoalsPreviewCard(
                              goals: goals,
                              currencyCode: currencyCode,
                              onManage: () => context.push('/savings'),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _BudgetsPreviewCard(
                        budgets: budgets,
                        currencyCode: currencyCode,
                        onManage: () => context.go('/budgets'),
                      ),
                      const SizedBox(height: 16),
                      _GoalsPreviewCard(
                        goals: goals,
                        currencyCode: currencyCode,
                        onManage: () => context.push('/savings'),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Recent transactions
                    SectionHeader(
                      title: 'Recent Transactions',
                      subtitle: 'Latest activity across your ledger',
                      actionLabel: 'See all',
                      onAction: () => context.go('/transactions'),
                    ),
                    const SizedBox(height: 8),
                    if (recentTx.isEmpty)
                      Card(
                        child: EmptyStateView(
                          icon: Icons.wallet_outlined,
                          title: 'Your ledger is empty',
                          message:
                              'Start by adding your first income or expense to bring your dashboard to life.',
                          actionLabel: 'Add Transaction',
                          onAction: () => showTransactionFormSheet(context),
                        ),
                      )
                    else
                      Card(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: recentTx.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            indent: 68,
                            color: fin.cardBorder.withValues(alpha: 0.7),
                          ),
                          itemBuilder: (ctx, i) {
                            final tx = recentTx[i];
                            final cat = catMap[tx.categoryId];
                            return TransactionTile(
                              transaction: tx,
                              category: cat,
                              currencyCode: currencyCode,
                              onTap: () => showTransactionDetailSheet(
                                ctx,
                                transaction: tx,
                                category: cat,
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  const _HeroBalanceCard({
    required this.totalBalance,
    required this.income,
    required this.expense,
    required this.savings,
    required this.currencyCode,
    required this.rangeLabel,
  });

  final double totalBalance;
  final double income;
  final double expense;
  final double savings;
  final String currencyCode;
  final String rangeLabel;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [fin.heroGradientStart, fin.heroGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: fin.heroGradientStart.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total Balance',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  rangeLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AmountText(
            totalBalance,
            currencyCode: currencyCode,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroMiniStat(
                    icon: Icons.south_west_rounded,
                    label: 'Income',
                    value: CurrencyFormatter.format(
                      income,
                      currencyCode: currencyCode,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: _HeroMiniStat(
                    icon: Icons.north_east_rounded,
                    label: 'Expenses',
                    value: CurrencyFormatter.format(
                      expense,
                      currencyCode: currencyCode,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: _HeroMiniStat(
                    icon: Icons.savings_outlined,
                    label: 'Savings',
                    value: CurrencyFormatter.format(
                      savings,
                      currencyCode: currencyCode,
                      showSign: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white.withValues(alpha: 0.85), size: 14),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.finColors.subtleText,
                  ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _BudgetsPreviewCard extends StatelessWidget {
  const _BudgetsPreviewCard({
    required this.budgets,
    required this.currencyCode,
    required this.onManage,
  });

  final List<BudgetProgress> budgets;
  final String currencyCode;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Budget Progress',
              subtitle: 'This month',
              actionLabel: 'Manage',
              onAction: onManage,
            ),
            const SizedBox(height: 12),
            if (budgets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No budgets set for this month yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fin.subtleText,
                  ),
                ),
              )
            else
              for (final item in budgets.take(4)) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.budget.categoryName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${CurrencyFormatter.format(item.spent, currencyCode: currencyCode)} / ${CurrencyFormatter.format(item.budget.limitAmount, currencyCode: currencyCode)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: fin.subtleText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: item.clampedRatio,
                    minHeight: 8,
                    backgroundColor: fin.cardBorder.withValues(alpha: 0.6),
                    color: switch (item.status) {
                      BudgetStatus.exceeded => fin.expense,
                      BudgetStatus.approaching => fin.warning,
                      BudgetStatus.healthy => fin.income,
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _GoalsPreviewCard extends StatelessWidget {
  const _GoalsPreviewCard({
    required this.goals,
    required this.currencyCode,
    required this.onManage,
  });

  final List<SavingsGoalModel> goals;
  final String currencyCode;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Savings Goals',
              subtitle: 'Personal target tracking',
              actionLabel: 'View all',
              onAction: onManage,
            ),
            const SizedBox(height: 12),
            if (goals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Create a savings goal to track targets like a laptop or emergency fund.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fin.subtleText,
                  ),
                ),
              )
            else
              for (final goal in goals.take(4)) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${goal.percentage.clamp(0, 999).toStringAsFixed(0)}%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: fin.savings,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: goal.ratio,
                    minHeight: 8,
                    backgroundColor: fin.cardBorder.withValues(alpha: 0.6),
                    color: fin.savings,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${CurrencyFormatter.format(goal.currentAmount, currencyCode: currencyCode)} of ${CurrencyFormatter.format(goal.targetAmount, currencyCode: currencyCode)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: fin.subtleText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}
