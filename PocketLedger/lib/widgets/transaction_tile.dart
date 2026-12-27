import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/category_icons.dart';
import '../core/utils/date_utils.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'amount_text.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currencyCode,
    this.category,
    this.onTap,
    this.showDate = true,
  });

  final TransactionModel transaction;
  final String currencyCode;
  final CategoryModel? category;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final accent = transaction.isIncome ? fin.income : fin.expense;
    final iconColor = category != null
        ? Color(category!.colorValue)
        : accent;
    final iconData = category != null
        ? CategoryIcons.byKey(category!.iconKey)
        : (transaction.isIncome
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded);

    final subtitleParts = <String>[
      transaction.categoryName,
      if (transaction.paymentMethod.isNotEmpty) transaction.paymentMethod,
      if (showDate) AppDateUtils.formatShort(transaction.date),
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: fin.subtleText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AmountText(
              transaction.isIncome ? transaction.amount : -transaction.amount,
              currencyCode: currencyCode,
              showSign: true,
              style: theme.textTheme.titleSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
