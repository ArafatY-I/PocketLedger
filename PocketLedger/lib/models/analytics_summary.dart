import 'transaction_model.dart';

class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.colorValue,
    required this.iconKey,
    required this.count,
  });

  final String categoryId;
  final String categoryName;
  final double amount;
  final int colorValue;
  final String iconKey;
  final int count;
}

class PeriodPoint {
  const PeriodPoint({
    required this.label,
    required this.date,
    required this.income,
    required this.expense,
  });

  final String label;
  final DateTime date;
  final double income;
  final double expense;

  double get netSavings => income - expense;
}

class FinancialSummary {
  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.allTimeBalance,
    required this.transactionCount,
    required this.expenseByCategory,
    required this.incomeByCategory,
    required this.monthlySeries,
    required this.previousIncome,
    required this.previousExpense,
  });

  final double totalIncome;
  final double totalExpense;
  final double allTimeBalance;
  final int transactionCount;
  final List<CategoryTotal> expenseByCategory;
  final List<CategoryTotal> incomeByCategory;
  final List<PeriodPoint> monthlySeries;
  final double previousIncome;
  final double previousExpense;

  double get netSavings => totalIncome - totalExpense;
  double get previousSavings => previousIncome - previousExpense;

  double? get incomeChangePercent => _pctChange(previousIncome, totalIncome);
  double? get expenseChangePercent => _pctChange(previousExpense, totalExpense);
  double? get savingsChangePercent => _pctChange(previousSavings, netSavings);

  static double? _pctChange(double previous, double current) {
    if (previous.abs() < 0.001) return null;
    return ((current - previous) / previous.abs()) * 100;
  }

  static FinancialSummary compute({
    required List<TransactionModel> allTransactions,
    required List<TransactionModel> rangeTransactions,
    required List<TransactionModel> previousRangeTransactions,
    required Map<String, ({int colorValue, String iconKey})> categoryMeta,
    int monthsForSeries = 6,
    DateTime? referenceDate,
  }) {
    double allIncome = 0;
    double allExpense = 0;
    for (final tx in allTransactions) {
      if (tx.isIncome) {
        allIncome += tx.amount;
      } else {
        allExpense += tx.amount;
      }
    }

    double rangeIncome = 0;
    double rangeExpense = 0;
    final expMap = <String, _MutableCategory>{};
    final incMap = <String, _MutableCategory>{};

    for (final tx in rangeTransactions) {
      final meta = categoryMeta[tx.categoryId] ??
          (colorValue: 0xFF64748B, iconKey: 'category');
      if (tx.isIncome) {
        rangeIncome += tx.amount;
        final bucket = incMap.putIfAbsent(
          tx.categoryId,
          () => _MutableCategory(
            id: tx.categoryId,
            name: tx.categoryName,
            colorValue: meta.colorValue,
            iconKey: meta.iconKey,
          ),
        );
        bucket.amount += tx.amount;
        bucket.count += 1;
      } else {
        rangeExpense += tx.amount;
        final bucket = expMap.putIfAbsent(
          tx.categoryId,
          () => _MutableCategory(
            id: tx.categoryId,
            name: tx.categoryName,
            colorValue: meta.colorValue,
            iconKey: meta.iconKey,
          ),
        );
        bucket.amount += tx.amount;
        bucket.count += 1;
      }
    }

    double prevIncome = 0;
    double prevExpense = 0;
    for (final tx in previousRangeTransactions) {
      if (tx.isIncome) {
        prevIncome += tx.amount;
      } else {
        prevExpense += tx.amount;
      }
    }

    final expList = expMap.values
        .map(
          (b) => CategoryTotal(
            categoryId: b.id,
            categoryName: b.name,
            amount: b.amount,
            colorValue: b.colorValue,
            iconKey: b.iconKey,
            count: b.count,
          ),
        )
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final incList = incMap.values
        .map(
          (b) => CategoryTotal(
            categoryId: b.id,
            categoryName: b.name,
            amount: b.amount,
            colorValue: b.colorValue,
            iconKey: b.iconKey,
            count: b.count,
          ),
        )
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final ref = referenceDate ?? DateTime.now();
    final series = <PeriodPoint>[];
    for (var i = monthsForSeries - 1; i >= 0; i--) {
      final monthDate = DateTime(ref.year, ref.month - i, 1);
      double mIncome = 0;
      double mExpense = 0;
      for (final tx in allTransactions) {
        if (tx.date.year == monthDate.year &&
            tx.date.month == monthDate.month) {
          if (tx.isIncome) {
            mIncome += tx.amount;
          } else {
            mExpense += tx.amount;
          }
        }
      }
      series.add(
        PeriodPoint(
          label: _monthNames[monthDate.month - 1],
          date: monthDate,
          income: mIncome,
          expense: mExpense,
        ),
      );
    }

    return FinancialSummary(
      totalIncome: rangeIncome,
      totalExpense: rangeExpense,
      allTimeBalance: allIncome - allExpense,
      transactionCount: rangeTransactions.length,
      expenseByCategory: expList,
      incomeByCategory: incList,
      monthlySeries: series,
      previousIncome: prevIncome,
      previousExpense: prevExpense,
    );
  }

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
}

class _MutableCategory {
  _MutableCategory({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
  });

  final String id;
  final String name;
  final int colorValue;
  final String iconKey;
  double amount = 0;
  int count = 0;
}
