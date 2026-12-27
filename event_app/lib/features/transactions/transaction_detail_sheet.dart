import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/date_utils.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/offline_banner.dart';
import 'transaction_form_sheet.dart';

Future<void> showTransactionDetailSheet(
  BuildContext context, {
  required TransactionModel transaction,
  CategoryModel? category,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (ctx) => TransactionDetailSheet(
      transaction: transaction,
      category: category,
    ),
  );
}

class TransactionDetailSheet extends ConsumerWidget {
  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    this.category,
  });

  final TransactionModel transaction;
  final CategoryModel? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final accent = transaction.isIncome ? fin.income : fin.expense;
    final catColor = category != null ? Color(category!.colorValue) : accent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  category != null
                      ? CategoryIcons.byKey(category!.iconKey)
                      : Icons.receipt_long_rounded,
                  color: catColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      style: theme.textTheme.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        transaction.type.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: fin.cardBorder),
            ),
            child: Center(
              child: AmountText(
                transaction.isIncome ? transaction.amount : -transaction.amount,
                currencyCode: currencyCode,
                showSign: true,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DetailRow(label: 'Category', value: transaction.categoryName),
          _DetailRow(
            label: 'Date',
            value: AppDateUtils.formatShort(transaction.date),
          ),
          if (transaction.paymentMethod.isNotEmpty)
            _DetailRow(
              label: 'Payment method',
              value: transaction.paymentMethod,
            ),
          if (transaction.description.isNotEmpty)
            _DetailRow(label: 'Description', value: transaction.description),
          _DetailRow(
            label: 'Last updated',
            value: AppDateUtils.formatShort(transaction.updatedAt),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.4)),
                  ),
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Delete transaction?',
                      message:
                          'Are you sure you want to permanently delete "${transaction.title}"? This will update your balances and reports.',
                    );
                    if (!confirmed || !context.mounted) return;
                    final uid = ref.read(currentUidProvider);
                    if (uid == null) return;
                    await ref.read(financeRepositoryProvider).deleteTransaction(
                          uid: uid,
                          transactionId: transaction.id,
                        );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    showTransactionFormSheet(context, existing: transaction);
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit Transaction'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.finColors.subtleText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
