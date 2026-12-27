import 'package:event_app/models/analytics_summary.dart';
import 'package:event_app/models/budget_model.dart';
import 'package:event_app/models/savings_goal_model.dart';
import 'package:event_app/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionModel _tx({
  required String id,
  required double amount,
  required TransactionType type,
  required String categoryId,
  required String categoryName,
  required DateTime date,
}) {
  return TransactionModel(
    id: id,
    userId: 'user_1',
    title: 'Sample $id',
    amount: amount,
    type: type,
    categoryId: categoryId,
    categoryName: categoryName,
    date: date,
    description: '',
    paymentMethod: 'Cash',
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  group('FinancialSummary', () {
    test('handles empty datasets gracefully', () {
      final summary = FinancialSummary.compute(
        allTransactions: const [],
        rangeTransactions: const [],
        previousRangeTransactions: const [],
        categoryMeta: const {},
      );
      expect(summary.totalIncome, 0);
      expect(summary.totalExpense, 0);
      expect(summary.allTimeBalance, 0);
      expect(summary.netSavings, 0);
      expect(summary.expenseByCategory, isEmpty);
      expect(summary.incomeChangePercent, isNull);
      expect(summary.monthlySeries.length, 6);
    });

    test('computes totals, rankings, and period comparison accurately', () {
      final ref = DateTime(2026, 12, 15);
      final prev = DateTime(2026, 11, 10);
      final all = [
        _tx(
          id: '1',
          amount: 50000,
          type: TransactionType.income,
          categoryId: 'inc_salary',
          categoryName: 'Salary',
          date: ref,
        ),
        _tx(
          id: '2',
          amount: 4000,
          type: TransactionType.expense,
          categoryId: 'exp_food',
          categoryName: 'Food',
          date: ref,
        ),
        _tx(
          id: '3',
          amount: 1500,
          type: TransactionType.expense,
          categoryId: 'exp_transport',
          categoryName: 'Transport',
          date: ref,
        ),
        _tx(
          id: '4',
          amount: 40000,
          type: TransactionType.income,
          categoryId: 'inc_salary',
          categoryName: 'Salary',
          date: prev,
        ),
        _tx(
          id: '5',
          amount: 2000,
          type: TransactionType.expense,
          categoryId: 'exp_food',
          categoryName: 'Food',
          date: prev,
        ),
      ];

      final current = all.where((t) => t.date.month == 12).toList();
      final previous = all.where((t) => t.date.month == 11).toList();

      final summary = FinancialSummary.compute(
        allTransactions: all,
        rangeTransactions: current,
        previousRangeTransactions: previous,
        categoryMeta: const {
          'exp_food': (colorValue: 0xFFEA580C, iconKey: 'restaurant'),
          'exp_transport': (colorValue: 0xFF2563EB, iconKey: 'directions_car'),
        },
        referenceDate: ref,
      );

      expect(summary.totalIncome, 50000);
      expect(summary.totalExpense, 5500);
      expect(summary.netSavings, 44500);
      expect(summary.allTimeBalance, 82500);
      expect(summary.expenseByCategory.first.categoryName, 'Food');
      expect(summary.expenseByCategory.first.amount, 4000);
      expect(summary.incomeChangePercent, closeTo(25.0, 0.01));
    });
  });

  group('BudgetProgress', () {
    final now = DateTime(2026, 12, 1);
    final budget = BudgetModel(
      id: '2026-12_exp_food',
      userId: 'u1',
      categoryId: 'exp_food',
      categoryName: 'Food',
      monthKey: '2026-12',
      limitAmount: 5000,
      warningThreshold: 0.8,
      createdAt: now,
      updatedAt: now,
    );

    test('reports healthy, approaching, and exceeded states', () {
      final healthy = BudgetProgress(budget: budget, spent: 2500);
      expect(healthy.status, BudgetStatus.healthy);
      expect(healthy.remaining, 2500);

      final approaching = BudgetProgress(budget: budget, spent: 4000);
      expect(approaching.status, BudgetStatus.approaching);
      expect(approaching.percentage, closeTo(80.0, 0.01));

      final exceeded = BudgetProgress(budget: budget, spent: 5600);
      expect(exceeded.status, BudgetStatus.exceeded);
      expect(exceeded.remaining, -600);
      expect(exceeded.clampedRatio, 1.0);
    });
  });

  group('SavingsGoalModel', () {
    test('calculates remaining and completion accurately', () {
      final now = DateTime(2026, 12, 1);
      final goal = SavingsGoalModel(
        id: 'g1',
        userId: 'u1',
        name: 'Buy a laptop',
        targetAmount: 80000,
        currentAmount: 20000,
        targetDate: null,
        note: '',
        createdAt: now,
        updatedAt: now,
      );
      expect(goal.remaining, 60000);
      expect(goal.percentage, closeTo(25.0, 0.01));
      expect(goal.isCompleted, isFalse);

      final completed = goal.copyWith(currentAmount: 85000);
      expect(completed.remaining, 0);
      expect(completed.ratio, 1.0);
      expect(completed.isCompleted, isTrue);
    });
  });
}
