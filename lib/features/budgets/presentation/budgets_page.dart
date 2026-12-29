import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/repositories/budget_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../transactions/presentation/providers/transaction_providers.dart';
import 'providers/budget_providers.dart';

/// Budget Management screen matching Stitch "5. Budget Management",
/// backed by Drift SQLite and integer paise.
class BudgetsPage extends ConsumerWidget {
  const BudgetsPage({super.key});

  Future<void> _showBudgetDialog(
    BuildContext context,
    WidgetRef ref, {
    BudgetProgressItem? existing,
  }) async {
    final categoriesAsync =
        ref.read(categoriesProvider(TransactionEntryType.expense));
    if (categoriesAsync.hasError) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Unable to load categories: ${categoriesAsync.error}'),
          ),
        );
      return;
    }

    final categories = categoriesAsync.value ?? const <CategoryEntity>[];
    if (existing == null && categories.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No expense categories available yet. Please try again.'),
          ),
        );
      return;
    }

    final monthKey = ref.read(currentMonthKeyProvider);
    final currentSummary = ref.read(currentMonthBudgetSummaryProvider).value;
    final existingCategoryIds = {
      for (final item in currentSummary?.items ?? const <BudgetProgressItem>[])
        item.budget.categoryId,
    };

    final resultMessage = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BudgetDialog(
        categories: categories,
        monthKey: monthKey,
        existingCategoryIds: existingCategoryIds,
        existing: existing,
      ),
    );

    if (resultMessage != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(resultMessage)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summaryAsync = ref.watch(currentMonthBudgetSummaryProvider);
    // Keep autoDispose expense categories stream active while on this screen.
    ref.watch(categoriesProvider(TransactionEntryType.expense));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Budgets'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () {
              final isDark = theme.brightness == Brightness.dark;
              ref
                  .read(themeModeProvider.notifier)
                  .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
            icon: const Icon(Icons.contrast_rounded),
          ),
          IconButton(
            tooltip: 'Create budget',
            onPressed: () => _showBudgetDialog(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: summaryAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Padding(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Unable to load budgets: $err'),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Retry',
                        variant: AppButtonVariant.secondary,
                        onPressed: () =>
                            ref.invalidate(currentMonthBudgetSummaryProvider),
                      ),
                    ],
                  ),
                ),
              ),
              data: (summary) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    AppSpacing.md,
                    AppSpacing.pageHorizontal,
                    AppSpacing.xxl,
                  ),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Remaining this month',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                              Text(
                                '${summary.percentUsed}% used',
                                style: AppTextStyles.tabular(
                                  theme.textTheme.labelSmall!.copyWith(
                                    color: summary.remainingPaise < 0
                                        ? colorScheme.error
                                        : colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            MoneyFormatter.formatPaise(
                              summary.remainingPaise,
                              showDecimals: false,
                            ),
                            style: AppTextStyles.tabular(
                              theme.textTheme.displaySmall!,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: AppSpacing.borderRadiusPill,
                            child: LinearProgressIndicator(
                              value: summary.ratio,
                              minHeight: 8,
                              backgroundColor: colorScheme.surfaceContainer,
                              color: summary.remainingPaise < 0
                                  ? colorScheme.error
                                  : colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${MoneyFormatter.formatPaise(summary.totalSpentPaise, showDecimals: false)} spent',
                                style: AppTextStyles.tabular(
                                  theme.textTheme.labelSmall!,
                                ),
                              ),
                              Text(
                                '${MoneyFormatter.formatPaise(summary.totalCapPaise, showDecimals: false)} total cap',
                                style: AppTextStyles.tabular(
                                  theme.textTheme.labelSmall!,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Category limits', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.md),
                    if (summary.items.isEmpty)
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.xxl,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.pie_chart_outline_rounded,
                              size: AppSpacing.iconLg + 4,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No category budgets yet',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Set monthly caps for groceries, dining, utilities, and more to track your spending pace.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'Create budget',
                              icon: Icons.add_rounded,
                              onPressed: () => _showBudgetDialog(context, ref),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final item in summary.items) ...[
                        AppCard(
                          onTap: () => _showBudgetDialog(
                            context,
                            ref,
                            existing: item,
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainer,
                                      borderRadius: AppSpacing.borderRadiusMd,
                                    ),
                                    child: Icon(
                                      CategoryIcons.fromKey(
                                        item.budget.categoryIconKey,
                                      ),
                                      size: AppSpacing.iconMd,
                                      color: item.isOverBudget
                                          ? colorScheme.error
                                          : colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.budget.categoryName,
                                          style: theme.textTheme.labelLarge,
                                        ),
                                        Text(
                                          '${MoneyFormatter.formatPaise(item.spentPaise, showDecimals: false)} of ${MoneyFormatter.formatPaise(item.budget.limitPaise, showDecimals: false)} spent',
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    item.isOverBudget
                                        ? '${MoneyFormatter.formatPaise(item.spentPaise - item.budget.limitPaise, showDecimals: false)} over'
                                        : '${MoneyFormatter.formatPaise(item.remainingPaise, showDecimals: false)} left',
                                    style: AppTextStyles.tabular(
                                      theme.textTheme.labelMedium!.copyWith(
                                        color: item.isOverBudget
                                            ? colorScheme.error
                                            : colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ClipRRect(
                                borderRadius: AppSpacing.borderRadiusPill,
                                child: LinearProgressIndicator(
                                  value: item.ratio,
                                  minHeight: 6,
                                  backgroundColor: colorScheme.surfaceContainer,
                                  color: item.isOverBudget
                                      ? colorScheme.error
                                      : colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetDialog extends ConsumerStatefulWidget {
  const _BudgetDialog({
    required this.categories,
    required this.monthKey,
    required this.existingCategoryIds,
    this.existing,
  });

  final List<CategoryEntity> categories;
  final String monthKey;
  final Set<String> existingCategoryIds;
  final BudgetProgressItem? existing;

  @override
  ConsumerState<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends ConsumerState<_BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late String? _selectedCategoryId;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedCategoryId = existing?.budget.categoryId;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : '${existing.budget.limitPaise ~/ 100}.${(existing.budget.limitPaise % 100).toString().padLeft(2, '0')}',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final categoryId = _selectedCategoryId;
    if (categoryId == null || categoryId.isEmpty) {
      setState(() => _errorMessage = 'Select an expense category.');
      return;
    }

    if (widget.existing == null &&
        widget.existingCategoryIds.contains(categoryId)) {
      setState(
        () => _errorMessage =
            'A budget already exists for this category this month.',
      );
      return;
    }

    final limitPaise = MoneyFormatter.parseToPaise(_amountController.text);
    if (limitPaise == null || limitPaise <= 0) {
      setState(() => _errorMessage = 'Enter a limit greater than ₹0');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(budgetControllerProvider.notifier).upsert(
            UpsertBudgetInput(
              categoryId: categoryId,
              limitPaise: limitPaise,
              monthKey: widget.monthKey,
            ),
          );
      if (mounted) {
        Navigator.of(context).pop(
          widget.existing == null
              ? 'Budget created successfully.'
              : 'Budget updated successfully.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Failed to save budget: $e';
        });
      }
    }
  }

  Future<void> _handleDelete() async {
    final existing = widget.existing;
    if (_isSaving || existing == null) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(budgetControllerProvider.notifier).delete(existing.budget.id);
      if (mounted) {
        Navigator.of(context).pop('Budget deleted.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Failed to delete budget: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final existing = widget.existing;

    return AlertDialog(
      title: Text(existing == null ? 'Create budget' : 'Edit budget'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (existing == null) ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                hint: const Text('Select category'),
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in widget.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Select an expense category';
                  }
                  if (widget.existingCategoryIds.contains(value)) {
                    return 'Budget already exists for this month';
                  }
                  return null;
                },
                onChanged: _isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _selectedCategoryId = value;
                          _errorMessage = null;
                        });
                      },
              ),
              const SizedBox(height: AppSpacing.md),
            ] else ...[
              Text(
                existing.budget.categoryName,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              controller: _amountController,
              label: 'Monthly limit (INR)',
              hint: '5000',
              prefixIcon: Icons.currency_rupee_rounded,
              enabled: !_isSaving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final paise = MoneyFormatter.parseToPaise(v ?? '');
                if (paise == null || paise <= 0) {
                  return 'Enter a limit greater than ₹0';
                }
                return null;
              },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (existing != null)
          TextButton(
            onPressed: _isSaving ? null : _handleDelete,
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _handleSave,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
