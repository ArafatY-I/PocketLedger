import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../models/analytics_summary.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../repositories/finance_repository.dart';
import 'auth_providers.dart';

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository();
});

final transactionsSyncProvider =
    StreamProvider<DataSyncSnapshot<List<TransactionModel>>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return Stream.value(
      const DataSyncSnapshot(
        items: [],
        isFromCache: false,
        hasPendingWrites: false,
      ),
    );
  }
  return ref.watch(financeRepositoryProvider).watchTransactions(uid);
});

final transactionsProvider = Provider<AsyncValue<List<TransactionModel>>>((ref) {
  return ref.watch(transactionsSyncProvider).whenData((snap) => snap.items);
});

final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(financeRepositoryProvider).watchCategories(uid);
});

final budgetsSyncProvider =
    StreamProvider<DataSyncSnapshot<List<BudgetModel>>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return Stream.value(
      const DataSyncSnapshot(
        items: [],
        isFromCache: false,
        hasPendingWrites: false,
      ),
    );
  }
  return ref.watch(financeRepositoryProvider).watchBudgets(uid);
});

final budgetsProvider = Provider<AsyncValue<List<BudgetModel>>>((ref) {
  return ref.watch(budgetsSyncProvider).whenData((snap) => snap.items);
});

final savingsGoalsSyncProvider =
    StreamProvider<DataSyncSnapshot<List<SavingsGoalModel>>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return Stream.value(
      const DataSyncSnapshot(
        items: [],
        isFromCache: false,
        hasPendingWrites: false,
      ),
    );
  }
  return ref.watch(financeRepositoryProvider).watchSavingsGoals(uid);
});

final savingsGoalsProvider = Provider<AsyncValue<List<SavingsGoalModel>>>((ref) {
  return ref.watch(savingsGoalsSyncProvider).whenData((snap) => snap.items);
});

/// Tracks whether any Firestore stream is serving cached data or has pending
/// offline writes.
final syncStatusProvider = Provider<({bool isOfflineCache, bool hasPending})>((ref) {
  final tx = ref.watch(transactionsSyncProvider).value;
  final b = ref.watch(budgetsSyncProvider).value;
  final g = ref.watch(savingsGoalsSyncProvider).value;
  return (
    isOfflineCache: (tx?.isFromCache ?? false) ||
        (b?.isFromCache ?? false) ||
        (g?.isFromCache ?? false),
    hasPending: (tx?.hasPendingWrites ?? false) ||
        (b?.hasPendingWrites ?? false) ||
        (g?.hasPendingWrites ?? false),
  );
});

class DashboardRangeNotifier extends Notifier<DateTimeRange> {
  @override
  DateTimeRange build() {
    final now = DateTime.now();
    return DateTimeRange(
      start: AppDateUtils.startOfMonth(now),
      end: AppDateUtils.endOfMonth(now),
    );
  }

  void setRange(DateTimeRange range) {
    state = DateTimeRange(
      start: AppDateUtils.startOfDay(range.start),
      end: AppDateUtils.endOfDay(range.end),
    );
  }

  void shiftMonth(int delta) {
    final target = DateTime(state.start.year, state.start.month + delta, 1);
    state = DateTimeRange(
      start: AppDateUtils.startOfMonth(target),
      end: AppDateUtils.endOfMonth(target),
    );
  }
}

final dashboardDateRangeProvider =
    NotifierProvider<DashboardRangeNotifier, DateTimeRange>(
  DashboardRangeNotifier.new,
);

class SelectedBudgetMonthNotifier extends Notifier<String> {
  @override
  String build() => AppDateUtils.toMonthKey(DateTime.now());

  void setMonthKey(String monthKey) => state = monthKey;

  void shiftMonth(int delta) {
    final current = AppDateUtils.monthFromKey(state);
    final next = DateTime(current.year, current.month + delta, 1);
    state = AppDateUtils.toMonthKey(next);
  }
}

final selectedBudgetMonthProvider =
    NotifierProvider<SelectedBudgetMonthNotifier, String>(
  SelectedBudgetMonthNotifier.new,
);

final dashboardSummaryProvider = Provider<FinancialSummary>((ref) {
  final allTx = ref.watch(transactionsProvider).value ?? const [];
  final categories = ref.watch(categoriesProvider).value ?? const [];
  final range = ref.watch(dashboardDateRangeProvider);

  final durationDays = range.end.difference(range.start).inDays + 1;
  final prevEnd = range.start.subtract(const Duration(milliseconds: 1));
  final prevStart = AppDateUtils.startOfDay(
    prevEnd.subtract(Duration(days: durationDays - 1)),
  );

  final rangeTx = allTx
      .where((t) => AppDateUtils.isInRange(t.date, range.start, range.end))
      .toList();
  final prevTx = allTx
      .where((t) => AppDateUtils.isInRange(t.date, prevStart, prevEnd))
      .toList();

  final meta = {
    for (final c in categories)
      c.id: (colorValue: c.colorValue, iconKey: c.iconKey),
  };

  return FinancialSummary.compute(
    allTransactions: allTx,
    rangeTransactions: rangeTx,
    previousRangeTransactions: prevTx,
    categoryMeta: meta,
    referenceDate: range.end,
  );
});

final budgetProgressProvider = Provider<List<BudgetProgress>>((ref) {
  final monthKey = ref.watch(selectedBudgetMonthProvider);
  final budgets = ref.watch(budgetsProvider).value ?? const [];
  final transactions = ref.watch(transactionsProvider).value ?? const [];

  final monthBudgets = budgets.where((b) => b.monthKey == monthKey).toList();
  final monthExpenses = transactions.where(
    (t) => t.isExpense && AppDateUtils.toMonthKey(t.date) == monthKey,
  );

  return monthBudgets.map((budget) {
    final spent = monthExpenses
        .where((t) => t.categoryId == budget.categoryId)
        .fold<double>(0, (sum, t) => sum + t.amount);
    return BudgetProgress(budget: budget, spent: spent);
  }).toList();
});

final currentMonthBudgetProgressProvider = Provider<List<BudgetProgress>>((ref) {
  final monthKey = AppDateUtils.toMonthKey(DateTime.now());
  final budgets = ref.watch(budgetsProvider).value ?? const [];
  final transactions = ref.watch(transactionsProvider).value ?? const [];

  final monthBudgets = budgets.where((b) => b.monthKey == monthKey).toList();
  final monthExpenses = transactions.where(
    (t) => t.isExpense && AppDateUtils.toMonthKey(t.date) == monthKey,
  );

  return monthBudgets.map((budget) {
    final spent = monthExpenses
        .where((t) => t.categoryId == budget.categoryId)
        .fold<double>(0, (sum, t) => sum + t.amount);
    return BudgetProgress(budget: budget, spent: spent);
  }).toList();
});
