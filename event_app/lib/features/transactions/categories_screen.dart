import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/category_icons.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_providers.dart';
import '../../providers/finance_providers.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/offline_banner.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TransactionType _selectedType = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);
    final fin = context.finColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategoryDialog(context, type: _selectedType),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SegmentedButton<TransactionType>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Expenses'),
                      icon: Icon(Icons.arrow_upward_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward_rounded, size: 18),
                    ),
                  ],
                  selected: {_selectedType},
                  onSelectionChanged: (sel) =>
                      setState(() => _selectedType = sel.first),
                ),
              ),
              Expanded(
                child: catsAsync.when(
                  loading: () => const LoadingView(),
                  error: (e, _) => ErrorStateView(message: e.toString()),
                  data: (all) {
                    final list =
                        all.where((c) => c.type == _selectedType).toList();
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final cat = list[i];
                        final color = Color(cat.colorValue);
                        return Card(
                          child: ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                CategoryIcons.byKey(cat.iconKey),
                                color: color,
                              ),
                            ),
                            title: Text(cat.name, style: theme.textTheme.titleSmall),
                            subtitle: Text(
                              cat.isDefault ? 'Default category' : 'Custom category',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: fin.subtleText,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _openCategoryDialog(
                                    context,
                                    type: cat.type,
                                    existing: cat,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: theme.colorScheme.error,
                                  ),
                                  onPressed: () async {
                                    final ok = await showConfirmDialog(
                                      context,
                                      title: 'Delete category?',
                                      message:
                                          'Delete "${cat.name}"? Existing transactions keep their recorded category label.',
                                    );
                                    if (!ok) return;
                                    final uid = ref.read(currentUidProvider);
                                    if (uid == null) return;
                                    await ref
                                        .read(financeRepositoryProvider)
                                        .deleteCategory(
                                          uid: uid,
                                          categoryId: cat.id,
                                        );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCategoryDialog(
    BuildContext context, {
    required TransactionType type,
    CategoryModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var selectedIcon = existing?.iconKey ?? 'category';
    var selectedColor =
        existing?.colorValue ?? AppColors.categoryColors.first;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Category' : 'Edit Category'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Category name',
                        counterText: '',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Enter a name.' : null,
                    ),
                    const SizedBox(height: 16),
                    Text('Color', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in AppColors.categoryColors)
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () =>
                                setDialogState(() => selectedColor = c),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Color(c),
                                shape: BoxShape.circle,
                                border: selectedColor == c
                                    ? Border.all(
                                        color: Theme.of(ctx)
                                            .colorScheme
                                            .onSurface,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: selectedColor == c
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Icon', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final key in CategoryIcons.availableKeys)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                setDialogState(() => selectedIcon = key),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: selectedIcon == key
                                    ? Color(selectedColor).withValues(alpha: 0.2)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selectedIcon == key
                                      ? Color(selectedColor)
                                      : Theme.of(ctx).dividerColor,
                                ),
                              ),
                              child: Icon(
                                CategoryIcons.byKey(key),
                                size: 20,
                                color: selectedIcon == key
                                    ? Color(selectedColor)
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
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
                final uid = ref.read(currentUidProvider);
                if (uid == null) return;
                final repo = ref.read(financeRepositoryProvider);
                if (existing == null) {
                  await repo.createCategory(
                    uid: uid,
                    name: nameCtrl.text.trim(),
                    type: type,
                    iconKey: selectedIcon,
                    colorValue: selectedColor,
                  );
                } else {
                  await repo.updateCategory(
                    existing.copyWith(
                      name: nameCtrl.text.trim(),
                      iconKey: selectedIcon,
                      colorValue: selectedColor,
                    ),
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }
}
