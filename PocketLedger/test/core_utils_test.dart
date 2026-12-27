import 'package:event_app/core/constants/default_categories.dart';
import 'package:event_app/core/utils/csv_exporter.dart';
import 'package:event_app/core/utils/currency_formatter.dart';
import 'package:event_app/core/utils/date_utils.dart';
import 'package:event_app/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats BDT with Taka symbol by default', () {
      expect(CurrencyFormatter.format(5000), '৳5,000');
      expect(CurrencyFormatter.format(1250.5), '৳1,250.50');
    });

    test('supports signs and negative amounts', () {
      expect(CurrencyFormatter.format(500, showSign: true), '+৳500');
      expect(CurrencyFormatter.format(-250, showSign: true), '-৳250');
      expect(CurrencyFormatter.format(0, showSign: true), '৳0');
    });

    test('formats compact values', () {
      expect(CurrencyFormatter.format(2500, compact: true), '৳2.5k');
      expect(CurrencyFormatter.format(150000, compact: true), '৳1.5L');
    });

    test('supports switching currencies', () {
      expect(CurrencyFormatter.format(100, currencyCode: 'USD'), '\$100');
      expect(CurrencyFormatter.format(100.7, currencyCode: 'JPY'), '¥101');
    });
  });

  group('AppDateUtils', () {
    test('computes month keys and boundaries', () {
      final date = DateTime(2026, 12, 15, 14, 30);
      expect(AppDateUtils.toMonthKey(date), '2026-12');
      expect(AppDateUtils.startOfMonth(date), DateTime(2026, 12, 1));
      expect(AppDateUtils.endOfMonth(date).day, 31);
      expect(
        AppDateUtils.isInRange(
          date,
          AppDateUtils.startOfMonth(date),
          AppDateUtils.endOfMonth(date),
        ),
        isTrue,
      );
    });
  });

  group('DefaultCategories', () {
    test('includes all required income and expense categories', () {
      final categories =
          DefaultCategories.buildForUser('u1', DateTime(2026, 1, 1));
      final income = categories.where((c) => c.type == TransactionType.income);
      final expense =
          categories.where((c) => c.type == TransactionType.expense);
      expect(income.length, 6);
      expect(expense.length, 10);
      expect(categories.every((c) => c.userId == 'u1'), isTrue);
      expect(categories.every((c) => c.isDefault), isTrue);
    });
  });

  group('CsvExporter', () {
    test('escapes commas, quotes, and formula prefixes safely', () {
      final now = DateTime(2026, 12, 20);
      final csv = CsvExporter.encodeTransactions(
        [
          TransactionModel(
            id: 't1',
            userId: 'u1',
            title: 'Lunch, "Bistro"',
            amount: 450,
            type: TransactionType.expense,
            categoryId: 'exp_food',
            categoryName: 'Food',
            date: now,
            description: '=SUM(A1:A2)',
            paymentMethod: 'bKash',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        currencyCode: 'BDT',
      );
      expect(
        csv,
        contains(
          'Date,Title,Category,Type,Amount (BDT),Payment Method,Description',
        ),
      );
      expect(csv, contains('"Lunch, ""Bistro"""'));
      expect(csv, contains("'=SUM(A1:A2)"));
    });
  });
}
