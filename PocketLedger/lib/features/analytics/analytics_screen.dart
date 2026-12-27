import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../models/analytics_summary.dart';
import '../../providers/app_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_view.dart';
import '../dashboard/widgets/finance_charts.dart';

enum AnalyticsPeriod {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  yearly('Yearly'),
  custom('Custom');

  const AnalyticsPeriod(this.label);
  final String label;
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.monthly;
  DateTimeRange? _customRange;
  String? _selectedCategoryId;

  (DateTimeRange current, DateTimeRange previous) _resolveRanges() {
    final now = DateTime.now();
    switch (_period) {
      case AnalyticsPeriod.daily:
        final todayStart = AppDateUtils.startOfDay(now);
        final todayEnd = AppDateUtils.endOfDay(now);
        final yest = now.subtract(const Duration(days: 1));
        return (
          DateTimeRange(start: todayStart, end: todayEnd),
          DateTimeRange(
            start: AppDateUtils.startOfDay(yest),
            end: AppDateUtils.endOfDay(yest),
          ),
        );
      case AnalyticsPeriod.weekly:
        final start = AppDateUtils.startOfWeek(now);
        final end = AppDateUtils.endOfWeek(now);
        return (
          DateTimeRange(start: start, end: end),
          DateTimeRange(
            start: start.subtract(const Duration(days: 7)),
            end: end.subtract(const Duration(days: 7)),
          ),
        );
      case AnalyticsPeriod.monthly:
        final start = AppDateUtils.startOfMonth(now);
        final end = AppDateUtils.endOfMonth(now);
        final prevMonth = DateTime(now.year, now.month - 1, 1);
        return (
          DateTimeRange(start: start, end: end),
          DateTimeRange(
            start: AppDateUtils.startOfMonth(prevMonth),
            end: AppDateUtils.endOfMonth(prevMonth),
          ),
        );
      case AnalyticsPeriod.yearly:
        final start = AppDateUtils.startOfYear(now);
        final end = AppDateUtils.endOfYear(now);
        final prevYear = DateTime(now.year - 1, 1, 1);
        return (
          DateTimeRange(start: start, end: end),
          DateTimeRange(
            start: AppDateUtils.startOfYear(prevYear),
            end: AppDateUtils.endOfYear(prevYear),
          ),
        );
      case AnalyticsPeriod.custom:
        final range = _customRange ??
            DateTimeRange(
              start: AppDateUtils.startOfMonth(now),
              end: AppDateUtils.endOfMonth(now),
            );
        final days = range.end.difference(range.start).inDays + 1;
        final prevEnd = range.start.subtract(const Duration(milliseconds: 1));
        final prevStart = AppDateUtils.startOfDay(
          prevEnd.subtract(Duration(days: days - 1)),
        );
        return (range, DateTimeRange(start: prevStart, end: prevEnd));
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: AppDateUtils.startOfMonth(now),
            end: AppDateUtils.endOfMonth(now),
          ),
    );
    if (picked != null) {
      setState(() {
        _period = AnalyticsPeriod.custom;
        _customRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];

    final (currentRange, prevRange) = _resolveRanges();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Analytics'),
            Text(
              AppDateUtils.formatRange(currentRange.start, currentRange.end),
              style: theme.textTheme.bodySmall?.copyWith(color: fin.subtleText),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Custom date range',
            icon: const Icon(Icons.date_range_rounded),
            onPressed: _pickCustomRange,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: txAsync.when(
        loading: () => const LoadingView(message: 'Calculating reports...'),
        error: (err, _) => ErrorStateView(message: err.toString()),
        data: (allTx) {
          final filteredAll = _selectedCategoryId == null
              ? allTx
              : allTx
                  .where((t) => t.categoryId == _selectedCategoryId)
                  .toList();
          final rangeTx = filteredAll
              .where(
                (t) => AppDateUtils.isInRange(
                  t.date,
                  currentRange.start,
                  currentRange.end,
                ),
              )
              .toList();
          final prevTx = filteredAll
              .where(
                (t) => AppDateUtils.isInRange(
                  t.date,
                  prevRange.start,
                  prevRange.end,
                ),
              )
              .toList();

          final meta = {
            for (final c in categories)
              c.id: (colorValue: c.colorValue, iconKey: c.iconKey),
          };
          final summary = FinancialSummary.compute(
            allTransactions: filteredAll,
            rangeTransactions: rangeTx,
            previousRangeTransactions: prevTx,
            categoryMeta: meta,
            referenceDate: currentRange.end,
          );

          final isWide = MediaQuery.sizeOf(context).width >= 960;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final p in AnalyticsPeriod.values) ...[
                          ChoiceChip(
                            label: Text(p.label),
                            selected: _period == p,
                            onSelected: (_) {
                              if (p == AnalyticsPeriod.custom) {
                                _pickCustomRange();
                              } else {
                                setState(() => _period = p);
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedCategoryId,
                    decoration: const InputDecoration(
                      labelText: 'Filter by category',
                      prefixIcon: Icon(Icons.filter_list_rounded),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('All categories'),
                      ),
                      for (final cat in categories)
                        DropdownMenuItem(
                          value: cat.id,
                          child: Row(
                            children: [
                              Icon(
                                CategoryIcons.byKey(cat.iconKey),
                                size: 18,
                                color: Color(cat.colorValue),
                              ),
                              const SizedBox(width: 8),
                              Text('${cat.name} (${cat.type.label})'),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (val) =>
                        setState(() => _selectedCategoryId = val),
                  ),
                  const SizedBox(height: 16),

                  // KPI comparison cards
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      final cols = constraints.maxWidth >= 780 ? 3 : 1;
                      final spacing = 12.0;
                      final width = cols == 1
                          ? constraints.maxWidth
                          : (constraints.maxWidth - spacing * (cols - 1)) /
                              cols;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          SizedBox(
                            width: width,
                            child: _ComparisonCard(
                              label: 'Income',
                              amount: summary.totalIncome,
                              previousAmount: summary.previousIncome,
                              changePercent: summary.incomeChangePercent,
                              currencyCode: currencyCode,
                              accent: fin.income,
                              positiveIsGood: true,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ComparisonCard(
                              label: 'Expenses',
                              amount: summary.totalExpense,
                              previousAmount: summary.previousExpense,
                              changePercent: summary.expenseChangePercent,
                              currencyCode: currencyCode,
                              accent: fin.expense,
                              positiveIsGood: false,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _ComparisonCard(
                              label: 'Net Savings',
                              amount: summary.netSavings,
                              previousAmount: summary.previousSavings,
                              changePercent: summary.savingsChangePercent,
                              currencyCode: currencyCode,
                              accent: fin.savings,
                              positiveIsGood: true,
                              showSign: true,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  if (rangeTx.isEmpty)
                    const Card(
                      child: EmptyStateView(
                        icon: Icons.insights_outlined,
                        title: 'No data for this period',
                        message:
                            'Add transactions or switch to a wider date range to see reports and comparisons.',
                      ),
                    )
                  else ...[
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _ReportCard(
                              title: 'Expense Categories',
                              subtitle: 'Share of spending in selected range',
                              child: CategoryPieChart(
                                categories: summary.expenseByCategory,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ReportCard(
                              title: 'Top Spending Categories',
                              subtitle: 'Ranked highest to lowest',
                              child: _TopCategoriesList(
                                items: summary.expenseByCategory,
                                total: summary.totalExpense,
                                currencyCode: currencyCode,
                              ),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _ReportCard(
                        title: 'Expense Categories',
                        subtitle: 'Share of spending in selected range',
                        child: CategoryPieChart(
                          categories: summary.expenseByCategory,
                          currencyCode: currencyCode,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ReportCard(
                        title: 'Top Spending Categories',
                        subtitle: 'Ranked highest to lowest',
                        child: _TopCategoriesList(
                          items: summary.expenseByCategory,
                          total: summary.totalExpense,
                          currencyCode: currencyCode,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],

                  _ReportCard(
                    title: 'Income vs Expenses Trend',
                    subtitle: '6-month comparison',
                    child: IncomeExpenseBarChart(
                      points: summary.monthlySeries,
                      currencyCode: currencyCode,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _ReportCard(
                            title: 'Spending Trend',
                            subtitle: 'Monthly expenses',
                            child: SpendingTrendChart(
                              points: summary.monthlySeries,
                              currencyCode: currencyCode,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _ReportCard(
                            title: 'Income Trend',
                            subtitle: 'Monthly earnings',
                            child: SavingsTrendChart(
                              points: summary.monthlySeries
                                  .map(
                                    (p) => PeriodPoint(
                                      label: p.label,
                                      date: p.date,
                                      income: p.income,
                                      expense: 0,
                                    ),
                                  )
                                  .toList(),
                              currencyCode: currencyCode,
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _ReportCard(
                      title: 'Spending Trend',
                      subtitle: 'Monthly expenses',
                      child: SpendingTrendChart(
                        points: summary.monthlySeries,
                        currencyCode: currencyCode,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ReportCard(
                      title: 'Income Trend',
                      subtitle: 'Monthly earnings',
                      child: SavingsTrendChart(
                        points: summary.monthlySeries
                            .map(
                              (p) => PeriodPoint(
                                label: p.label,
                                date: p.date,
                                income: p.income,
                                expense: 0,
                              ),
                            )
                            .toList(),
                        currencyCode: currencyCode,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({
    required this.label,
    required this.amount,
    required this.previousAmount,
    required this.changePercent,
    required this.currencyCode,
    required this.accent,
    required this.positiveIsGood,
    this.showSign = false,
  });

  final String label;
  final double amount;
  final double previousAmount;
  final double? changePercent;
  final String currencyCode;
  final Color accent;
  final bool positiveIsGood;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;

    final delta = changePercent;
    final deltaColor = delta == null
        ? fin.subtleText
        : ((delta >= 0) == positiveIsGood ? fin.income : fin.expense);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: fin.subtleText,
                    ),
                  ),
                ),
                if (delta != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: deltaColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: deltaColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            AmountText(
              amount,
              currencyCode: currencyCode,
              showSign: showSign,
              style: theme.textTheme.headlineSmall?.copyWith(color: accent),
            ),
            const SizedBox(height: 4),
            Text(
              'Prev: ${CurrencyFormatter.format(previousAmount, currencyCode: currencyCode, showSign: showSign)}',
              style: theme.textTheme.bodySmall?.copyWith(color: fin.subtleText),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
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

class _TopCategoriesList extends StatelessWidget {
  const _TopCategoriesList({
    required this.items,
    required this.total,
    required this.currencyCode,
  });

  final List<CategoryTotal> items;
  final double total;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return Text(
        'No expense categories in this period.',
        style: theme.textTheme.bodyMedium?.copyWith(color: fin.subtleText),
      );
    }

    return Column(
      children: [
        for (final item in items.take(8)) ...[
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Color(item.colorValue).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  CategoryIcons.byKey(item.iconKey),
                  color: Color(item.colorValue),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.categoryName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        AmountText(
                          item.amount,
                          currencyCode: currencyCode,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: total <= 0 ? 0 : (item.amount / total).clamp(0, 1),
                        minHeight: 6,
                        backgroundColor: fin.cardBorder.withValues(alpha: 0.5),
                        color: Color(item.colorValue),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
