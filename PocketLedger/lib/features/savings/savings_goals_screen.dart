import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../models/savings_goal_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/amount_text.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/offline_banner.dart';

class SavingsGoalsScreen extends ConsumerWidget {
  const SavingsGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final goalsAsync = ref.watch(savingsGoalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openGoalForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Goal'),
      ),
      body: goalsAsync.when(
        loading: () => const LoadingView(message: 'Loading savings goals...'),
        error: (err, _) => ErrorStateView(message: err.toString()),
        data: (goals) {
          final totalTarget =
              goals.fold<double>(0, (s, g) => s + g.targetAmount);
          final totalSaved =
              goals.fold<double>(0, (s, g) => s + g.currentAmount);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: fin.savings.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 18, color: fin.savings),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Savings goals are personal tracking targets and do not represent a linked bank account.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (goals.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total Saved Toward Goals',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: fin.subtleText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AmountText(
                                    totalSaved,
                                    currencyCode: currencyCode,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(color: fin.savings),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Combined Target',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: fin.subtleText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                AmountText(
                                  totalTarget,
                                  currencyCode: currencyCode,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (goals.isEmpty)
                    Card(
                      child: EmptyStateView(
                        icon: Icons.savings_outlined,
                        title: 'No savings goals yet',
                        message:
                            'Create a goal like Emergency Fund, Buy a Laptop, or Travel to stay motivated.',
                        actionLabel: 'Create Goal',
                        onAction: () => _openGoalForm(context),
                      ),
                    )
                  else
                    for (final goal in goals) ...[
                      _GoalCard(
                        goal: goal,
                        currencyCode: currencyCode,
                        onAdd: () =>
                            _adjustAmountDialog(context, ref, goal, isAdd: true),
                        onWithdraw: () => _adjustAmountDialog(
                          context,
                          ref,
                          goal,
                          isAdd: false,
                        ),
                        onEdit: () => _openGoalForm(context, existing: goal),
                        onDelete: () async {
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Delete goal?',
                            message:
                                'Remove "${goal.name}" from your savings goals?',
                          );
                          if (!ok) return;
                          final uid = ref.read(currentUidProvider);
                          if (uid == null) return;
                          await ref
                              .read(financeRepositoryProvider)
                              .deleteSavingsGoal(uid: uid, goalId: goal.id);
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openGoalForm(
    BuildContext context, {
    SavingsGoalModel? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: _GoalFormSheet(existing: existing),
      ),
    );
  }

  Future<void> _adjustAmountDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoalModel goal, {
    required bool isAdd,
  }) async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final currencyCode = ref.read(currencyCodeProvider);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAdd ? 'Add to ${goal.name}' : 'Withdraw from ${goal.name}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '${CurrencyFormatter.symbol(currencyCode)} ',
              helperText: isAdd
                  ? 'Remaining: ${CurrencyFormatter.format(goal.remaining, currencyCode: currencyCode)}'
                  : 'Available: ${CurrencyFormatter.format(goal.currentAmount, currencyCode: currencyCode)}',
            ),
            validator: (v) {
              final amount = double.tryParse((v ?? '').trim());
              if (amount == null || amount <= 0) {
                return 'Enter an amount greater than 0.';
              }
              if (!isAdd && amount > goal.currentAmount) {
                return 'Cannot withdraw more than saved amount.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final amount = double.parse(ctrl.text.trim());
              await ref.read(financeRepositoryProvider).adjustGoalAmount(
                    goal: goal,
                    delta: isAdd ? amount : -amount,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(isAdd ? 'Add Money' : 'Withdraw'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.currencyCode,
    required this.onAdd,
    required this.onWithdraw,
    required this.onEdit,
    required this.onDelete,
  });

  final SavingsGoalModel goal;
  final String currencyCode;
  final VoidCallback onAdd;
  final VoidCallback onWithdraw;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final barColor = goal.isCompleted ? fin.income : fin.savings;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: barColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    goal.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.savings_rounded,
                    color: barColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.name, style: theme.textTheme.titleMedium),
                      if (goal.targetDate != null)
                        Text(
                          'Target: ${AppDateUtils.formatShort(goal.targetDate!)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: fin.subtleText,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: goal.ratio,
                minHeight: 10,
                backgroundColor: fin.cardBorder.withValues(alpha: 0.6),
                color: barColor,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${CurrencyFormatter.format(goal.currentAmount, currencyCode: currencyCode)} of ${CurrencyFormatter.format(goal.targetAmount, currencyCode: currencyCode)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: fin.subtleText,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  '${goal.percentage.clamp(0, 999).toStringAsFixed(0)}%',
                  style: theme.textTheme.titleSmall?.copyWith(color: barColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              goal.isCompleted
                  ? 'Goal reached!'
                  : '${CurrencyFormatter.format(goal.remaining, currencyCode: currencyCode)} left to reach target',
              style: theme.textTheme.bodySmall?.copyWith(
                color: goal.isCompleted ? fin.income : fin.subtleText,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (goal.note.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                goal.note,
                style: theme.textTheme.bodySmall?.copyWith(color: fin.subtleText),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Money'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: goal.currentAmount > 0 ? onWithdraw : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    label: const Text('Withdraw'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalFormSheet extends ConsumerStatefulWidget {
  const _GoalFormSheet({this.existing});
  final SavingsGoalModel? existing;

  @override
  ConsumerState<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends ConsumerState<_GoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _initialController;
  late final TextEditingController _noteController;
  DateTime? _targetDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameController = TextEditingController(text: ex?.name ?? '');
    _targetController = TextEditingController(
      text: ex != null ? ex.targetAmount.toStringAsFixed(0) : '',
    );
    _initialController = TextEditingController(
      text: ex != null ? ex.currentAmount.toStringAsFixed(0) : '0',
    );
    _noteController = TextEditingController(text: ex?.note ?? '');
    _targetDate = ex?.targetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _initialController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final target = double.parse(_targetController.text.trim());
    final saved = double.tryParse(_initialController.text.trim()) ?? 0;

    setState(() => _saving = true);
    try {
      final repo = ref.read(financeRepositoryProvider);
      if (widget.existing == null) {
        await repo.createSavingsGoal(
          uid: uid,
          name: _nameController.text,
          targetAmount: target,
          initialAmount: saved,
          targetDate: _targetDate,
          note: _noteController.text,
        );
      } else {
        await repo.updateSavingsGoal(
          widget.existing!.copyWith(
            name: _nameController.text.trim(),
            targetAmount: target,
            currentAmount: saved,
            targetDate: _targetDate,
            clearTargetDate: _targetDate == null,
            note: _noteController.text.trim(),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = ref.watch(currencyCodeProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'New Savings Goal' : 'Edit Goal',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Goal name',
                hintText: 'e.g., Buy a laptop, Emergency fund',
                counterText: '',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a goal name.' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _targetController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: 'Target amount',
                prefixText: '${CurrencyFormatter.symbol(currencyCode)} ',
              ),
              validator: (v) {
                final val = double.tryParse((v ?? '').trim());
                if (val == null || val <= 0 || val > AppConstants.maxAmount) {
                  return 'Enter a valid target amount.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _initialController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: 'Current saved amount',
                prefixText: '${CurrencyFormatter.symbol(currencyCode)} ',
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _targetDate ?? now.add(const Duration(days: 90)),
                  firstDate: now,
                  lastDate: DateTime(now.year + 20),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Target date (optional)',
                  prefixIcon: const Icon(Icons.event_outlined),
                  suffixIcon: _targetDate != null
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () => setState(() => _targetDate = null),
                        )
                      : null,
                ),
                child: Text(
                  _targetDate == null
                      ? 'No target date'
                      : AppDateUtils.formatShort(_targetDate!),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _noteController,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Why this goal matters...',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.existing == null ? 'Create Goal' : 'Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
