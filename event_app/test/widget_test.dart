import 'package:event_app/core/theme/app_theme.dart';
import 'package:event_app/models/transaction_model.dart';
import 'package:event_app/widgets/amount_text.dart';
import 'package:event_app/widgets/empty_state_view.dart';
import 'package:event_app/widgets/transaction_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AmountText and TransactionTile render cleanly in light mode', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 20);
    final tx = TransactionModel(
      id: 'tx1',
      userId: 'u1',
      title: 'Monthly Salary',
      amount: 45000,
      type: TransactionType.income,
      categoryId: 'inc_salary',
      categoryName: 'Salary',
      date: now,
      description: '',
      paymentMethod: 'Bank Transfer',
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              const AmountText(45000, currencyCode: 'BDT'),
              TransactionTile(transaction: tx, currencyCode: 'BDT'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('৳45,000'), findsOneWidget);
    expect(find.text('Monthly Salary'), findsOneWidget);
    expect(find.text('+৳45,000'), findsOneWidget);
  });

  testWidgets('EmptyStateView renders action button in dark mode', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: 'No transactions',
            message: 'Start tracking your finances.',
            actionLabel: 'Add transaction',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('No transactions'), findsOneWidget);
    await tester.tap(find.text('Add transaction'));
    expect(tapped, isTrue);
  });
}
