import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/category_icons.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';

Future<void> showTransactionFormSheet(
  BuildContext context, {
  TransactionType initialType = TransactionType.expense,
  TransactionModel? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: TransactionFormSheet(
        initialType: existing?.type ?? initialType,
        existing: existing,
      ),
    ),
  );
}

class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({
    super.key,
    required this.initialType,
    this.existing,
  });

  final TransactionType initialType;
  final TransactionModel? existing;

  @override
  ConsumerState<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;

  late TransactionType _type;
  late DateTime _date;
  String? _selectedCategoryId;
  String _paymentMethod = '';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = ex?.type ?? widget.initialType;
    _date = ex?.date ?? DateTime.now();
    _selectedCategoryId = ex?.categoryId;
    _paymentMethod = ex?.paymentMethod ?? '';
    _titleController = TextEditingController(text: ex?.title ?? '');
    _amountController = TextEditingController(
      text: ex != null
          ? (ex.amount % 1 == 0
              ? ex.amount.toStringAsFixed(0)
              : ex.amount.toStringAsFixed(2))
          : '',
    );
    _descriptionController = TextEditingController(text: ex?.description ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save(List<CategoryModel> availableCategories) async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(currentUidProvider);
    if (uid == null) {
      setState(() => _error = 'Please sign in again to save transactions.');
      return;
    }

    final category = availableCategories.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => availableCategories.first,
    );

    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0 || amount > AppConstants.maxAmount) {
      setState(() => _error = 'Enter a valid amount greater than 0.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final repo = ref.read(financeRepositoryProvider);
      if (widget.existing == null) {
        await repo.createTransaction(
          uid: uid,
          title: _titleController.text,
          amount: amount,
          type: _type,
          category: category,
          date: _date,
          description: _descriptionController.text,
          paymentMethod: _paymentMethod,
        );
      } else {
        await repo.updateTransaction(
          widget.existing!.copyWith(
            title: _titleController.text.trim(),
            amount: amount,
            type: _type,
            categoryId: category.id,
            categoryName: category.name,
            date: _date,
            description: _descriptionController.text.trim(),
            paymentMethod: _paymentMethod.trim(),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Failed to save transaction. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fin = context.finColors;
    final currencyCode = ref.watch(currencyCodeProvider);
    final allCategories = ref.watch(categoriesProvider).value ?? const [];
    final categories =
        allCategories.where((c) => c.type == _type).toList();

    if (categories.isNotEmpty &&
        (_selectedCategoryId == null ||
            !categories.any((c) => c.id == _selectedCategoryId))) {
      _selectedCategoryId = categories.first.id;
    }

    final isIncome = _type == TransactionType.income;
    final accent = isIncome ? fin.income : fin.expense;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'New Transaction'
                          : 'Edit Transaction',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                    _selectedCategoryId = null;
                  });
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return accent.withValues(alpha: 0.16);
                    }
                    return null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return accent;
                    return null;
                  }),
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: theme.colorScheme.onErrorContainer,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '${CurrencyFormatter.symbol(currencyCode)} ',
                  prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                  hintText: '0.00',
                ),
                validator: (value) {
                  final parsed = double.tryParse((value ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter an amount greater than 0.';
                  }
                  if (parsed > AppConstants.maxAmount) {
                    return 'Amount exceeds maximum allowed limit.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g., Grocery shopping, Monthly salary',
                  prefixIcon: Icon(Icons.edit_outlined),
                  counterText: '',
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter a title for this transaction.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              if (categories.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: fin.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'No categories found for this type. Add one in Categories first.',
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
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
                            const SizedBox(width: 10),
                            Text(cat.name),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (val) => setState(() => _selectedCategoryId = val),
                  validator: (val) =>
                      val == null ? 'Please select a category.' : null,
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        child: Text(AppDateUtils.formatShort(_date)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _paymentMethod.isEmpty ? null : _paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Payment (optional)',
                        prefixIcon: Icon(Icons.payment_outlined),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('None'),
                        ),
                        for (final method in AppConstants.paymentMethods)
                          DropdownMenuItem(value: method, child: Text(method)),
                      ],
                      onChanged: (val) =>
                          setState(() => _paymentMethod = val ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Add a note or memo...',
                  prefixIcon: Icon(Icons.notes_rounded),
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
                      onPressed: (_saving || categories.isEmpty)
                          ? null
                          : () => _save(categories),
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              widget.existing == null
                                  ? 'Save Transaction'
                                  : 'Update Transaction',
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
