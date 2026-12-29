import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/savings_goal_entity.dart';
import '../../../domain/repositories/goal_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import 'providers/goal_providers.dart';

/// Savings Goals screen matching Stitch "6. Savings Goals" (Emerald Cockpit),
/// backed by Drift SQLite and integer paise.
class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  Future<void> _showGoalDialog(
    BuildContext context,
    WidgetRef ref, {
    SavingsGoalEntity? existing,
  }) async {
    final titleController =
        TextEditingController(text: existing?.title ?? '');
    final targetController = TextEditingController(
      text: existing == null
          ? ''
          : '${existing.targetPaise ~/ 100}.${(existing.targetPaise % 100).toString().padLeft(2, '0')}',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'New goal' : 'Edit goal'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: titleController,
                label: 'Goal name',
                hint: 'e.g. Emergency fund',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: targetController,
                label: 'Target amount (INR)',
                hint: '50000',
                prefixIcon: Icons.currency_rupee_rounded,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final paise = MoneyFormatter.parseToPaise(v ?? '');
                  if (paise == null || paise <= 0) {
                    return 'Enter a target greater than ₹0';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          if (existing != null)
            TextButton(
              onPressed: () async {
                await ref
                    .read(goalControllerProvider.notifier)
                    .delete(existing.id);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(false);
                }
              },
              child: const Text('Delete'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final targetPaise = MoneyFormatter.parseToPaise(targetController.text);
      if (targetPaise != null && targetPaise > 0) {
        final controller = ref.read(goalControllerProvider.notifier);
        if (existing == null) {
          await controller.create(
            CreateGoalInput(
              title: titleController.text.trim(),
              targetPaise: targetPaise,
            ),
          );
        } else {
          await controller.updateGoal(
            UpdateGoalInput(
              id: existing.id,
              title: titleController.text.trim(),
              targetPaise: targetPaise,
              savedPaise: existing.savedPaise,
              targetDate: existing.targetDate,
              iconKey: existing.iconKey,
            ),
          );
        }
      }
    }

    titleController.dispose();
    targetController.dispose();
  }

  Future<void> _showContributeDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoalEntity goal,
  ) async {
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add funds to ${goal.title}'),
        content: Form(
          key: formKey,
          child: AppTextField(
            controller: amountController,
            label: 'Contribution (INR)',
            hint: '1000',
            prefixIcon: Icons.currency_rupee_rounded,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              final paise = MoneyFormatter.parseToPaise(v ?? '');
              if (paise == null || paise <= 0) {
                return 'Enter an amount greater than ₹0';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Add funds'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final paise = MoneyFormatter.parseToPaise(amountController.text);
      if (paise != null && paise > 0) {
        await ref.read(goalControllerProvider.notifier).contribute(goal.id, paise);
      }
    }
    amountController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summaryAsync = ref.watch(goalsSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Savings goals'),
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
            tooltip: 'New goal',
            onPressed: () => _showGoalDialog(context, ref),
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
                      Text('Unable to load goals: $err'),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Retry',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => ref.invalidate(goalsSummaryProvider),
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
                          Text(
                            'Total saved across goals',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            MoneyFormatter.formatPaise(summary.totalSavedPaise),
                            style: AppTextStyles.tabular(
                              theme.textTheme.displaySmall!,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            summary.goals.length == 1
                                ? '1 active goal'
                                : '${summary.goals.length} active goals',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (summary.goals.isEmpty)
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.xxl,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.savings_outlined,
                              size: AppSpacing.iconLg + 4,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No savings goals yet',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Create a target for an emergency fund, trip, or major purchase and track every contribution.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: 'New goal',
                              icon: Icons.add_rounded,
                              onPressed: () => _showGoalDialog(context, ref),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final goal in summary.goals) ...[
                        _GoalCard(
                          goal: goal,
                          onEdit: () =>
                              _showGoalDialog(context, ref, existing: goal),
                          onAddFunds: () =>
                              _showContributeDialog(context, ref, goal),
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

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onEdit,
    required this.onAddFunds,
  });

  final SavingsGoalEntity goal;
  final VoidCallback onEdit;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ratio = goal.targetPaise <= 0
        ? 0.0
        : (goal.savedPaise / goal.targetPaise).clamp(0.0, 1.0);
    final percent = goal.targetPaise <= 0
        ? 0
        : ((goal.savedPaise * 100) ~/ goal.targetPaise);

    return AppCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: AppSpacing.borderRadiusMd,
                ),
                child: Icon(
                  Icons.savings_outlined,
                  size: AppSpacing.iconMd,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(goal.title, style: theme.textTheme.titleMedium),
              ),
              Text(
                '$percent%',
                style: AppTextStyles.tabular(
                  theme.textTheme.labelMedium!.copyWith(
                    color: colorScheme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppSpacing.borderRadiusPill,
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: colorScheme.surfaceContainer,
              color: colorScheme.secondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${MoneyFormatter.formatPaise(goal.savedPaise, showDecimals: false)} saved',
                style: AppTextStyles.tabular(theme.textTheme.labelSmall!),
              ),
              Text(
                '${MoneyFormatter.formatPaise(goal.targetPaise, showDecimals: false)} target',
                style: AppTextStyles.tabular(theme.textTheme.labelSmall!),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Add funds',
            variant: AppButtonVariant.tonal,
            icon: Icons.add_rounded,
            isExpanded: true,
            onPressed: onAddFunds,
          ),
        ],
      ),
    );
  }
}
