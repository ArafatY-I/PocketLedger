import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/transaction_tile.dart';
import 'transaction_detail_sheet.dart';
import 'transaction_form_sheet.dart';

enum TransactionSort {
  newest('Newest first'),
  oldest('Oldest first'),
  highest('Highest amount'),
  lowest('Lowest amount');

  const TransactionSort(this.label);
  final String label;
}

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  TransactionType? _typeFilter;
  String? _categoryFilterId;
  TransactionSort _sort = TransactionSort.newest;
  DateTimeRange? _dateRange;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateRange ??
          DateTimeRange(
            start: AppDateUtils.startOfMonth(now),
            end: AppDateUtils.endOfMonth(now),
          ),
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in categories) c.id: c};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: 'Manage categories',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push('/categories'),
          ),
          PopupMenuButton<TransactionSort>(
            tooltip: 'Sort transactions',
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (_) => [
              for (final option in TransactionSort.values)
                PopupMenuItem(
                  value: option,
                  child: Row(
                    children: [
                      if (_sort == option)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: theme.colorScheme.primary,
                        )
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      Text(option.label),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTransactionFormSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: txAsync.when(
        loading: () => const LoadingView(message: 'Loading transactions...'),
        error: (err, _) => ErrorStateView(
          message: 'Could not load transactions: $err',
          onRetry: () => ref.invalidate(transactionsSyncProvider),
        ),
        data: (allTx) {
          final filtered = _filterAndSort(allTx);
          final incomeSum = filtered
              .where((t) => t.isIncome)
              .fold<double>(0, (s, t) => s + t.amount);
          final expenseSum = filtered
              .where((t) => t.isExpense)
              .fold<double>(0, (s, t) => s + t.amount);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (v) =>
                                setState(() => _searchQuery = v.trim().toLowerCase()),
                            decoration: InputDecoration(
                              hintText: 'Search title, category, note...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _TypeChip(
                                  label: 'All',
                                  selected: _typeFilter == null,
                                  onSelected: () =>
                                      setState(() => _typeFilter = null),
                                ),
                                const SizedBox(width: 8),
                                _TypeChip(
                                  label: 'Income',
                                  selected:
                                      _typeFilter == TransactionType.income,
                                  onSelected: () => setState(() =>
                                      _typeFilter = TransactionType.income),
                                ),
                                const SizedBox(width: 8),
                                _TypeChip(
                                  label: 'Expense',
                                  selected:
                                      _typeFilter == TransactionType.expense,
                                  onSelected: () => setState(() =>
                                      _typeFilter = TransactionType.expense),
                                ),
                                const SizedBox(width: 8),
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.date_range_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _dateRange == null
                                        ? 'Any date'
                                        : AppDateUtils.formatRange(
                                            _dateRange!.start,
                                            _dateRange!.end,
                                          ),
                                  ),
                                  onPressed: _pickDateRange,
                                ),
                                if (_dateRange != null) ...[
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'Clear date filter',
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    onPressed: () =>
                                        setState(() => _dateRange = null),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                if (categories.isNotEmpty)
                                  PopupMenuButton<String?>(
                                    tooltip: 'Filter by category',
                                    onSelected: (value) => setState(
                                      () => _categoryFilterId =
                                          value == '__all__' ? null : value,
                                    ),
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(
                                        value: '__all__',
                                        child: Text('All categories'),
                                      ),
                                      for (final c in categories)
                                        PopupMenuItem(
                                          value: c.id,
                                          child: Text(c.name),
                                        ),
                                    ],
                                    child: Chip(
                                      avatar: const Icon(
                                        Icons.filter_list_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        _categoryFilterId == null
                                            ? 'Category'
                                            : (catMap[_categoryFilterId]?.name ??
                                                'Category'),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _MiniStat(
                                    label: 'Showing',
                                    value: '${filtered.length}',
                                  ),
                                  _MiniStatWidget(
                                    label: 'Income',
                                    child: AmountText(
                                      incomeSum,
                                      currencyCode: currencyCode,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: fin.income),
                                    ),
                                  ),
                                  _MiniStatWidget(
                                    label: 'Expenses',
                                    child: AmountText(
                                      expenseSum,
                                      currencyCode: currencyCode,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(color: fin.expense),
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
                  if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: allTx.isEmpty
                            ? 'No transactions yet'
                            : 'No matching transactions',
                        message: allTx.isEmpty
                            ? 'Tap "Add" to record your first income or expense.'
                            : 'Try adjusting your search or filter criteria.',
                        actionLabel: allTx.isEmpty ? 'Add transaction' : null,
                        onAction: allTx.isEmpty
                            ? () => showTransactionFormSheet(context)
                            : null,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      sliver: SliverToBoxAdapter(
                        child: _GroupedTransactionList(
                          transactions: filtered,
                          categoryMap: catMap,
                          currencyCode: currencyCode,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<TransactionModel> _filterAndSort(List<TransactionModel> source) {
    final result = source.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_categoryFilterId != null && tx.categoryId != _categoryFilterId) {
        return false;
      }
      if (_dateRange != null &&
          !AppDateUtils.isInRange(tx.date, _dateRange!.start, _dateRange!.end)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final haystack =
            '${tx.title} ${tx.categoryName} ${tx.description} ${tx.paymentMethod}'
                .toLowerCase();
        if (!haystack.contains(_searchQuery)) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case TransactionSort.newest:
        result.sort((a, b) => b.date.compareTo(a.date));
      case TransactionSort.oldest:
        result.sort((a, b) => a.date.compareTo(b.date));
      case TransactionSort.highest:
        result.sort((a, b) => b.amount.compareTo(a.amount));
      case TransactionSort.lowest:
        result.sort((a, b) => a.amount.compareTo(b.amount));
    }
    return result;
  }
}

class _GroupedTransactionList extends StatelessWidget {
  const _GroupedTransactionList({
    required this.transactions,
    required this.categoryMap,
    required this.currencyCode,
  });

  final List<TransactionModel> transactions;
  final Map<String, CategoryModel> categoryMap;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final fin = context.finColors;

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          indent: 68,
          color: fin.cardBorder.withValues(alpha: 0.7),
        ),
        itemBuilder: (ctx, index) {
          final tx = transactions[index];
          final cat = categoryMap[tx.categoryId];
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
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.finColors.subtleText,
              ),
        ),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}

class _MiniStatWidget extends StatelessWidget {
  const _MiniStatWidget({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.finColors.subtleText,
              ),
        ),
        child,
      ],
    );
  }
}
