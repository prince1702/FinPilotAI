import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_paths.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/progress_ring.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/transaction_list_tile.dart';
import '../../budgets/presentation/providers/budget_providers.dart';
import '../../goals/presentation/providers/goal_providers.dart';
import 'providers/dashboard_providers.dart';

/// Home Dashboard matching Stitch "1. Home Dashboard" (Emerald Cockpit),
/// driven by live Drift SQLite streams and integer paise calculations.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  void _toggleTheme(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ref
        .read(themeModeProvider.notifier)
        .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final summary = summaryAsync.value;
    final budgetSummary = ref.watch(currentMonthBudgetSummaryProvider).value;
    final goalsSummary = ref.watch(goalsSummaryProvider).value;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.lg,
                AppSpacing.pageHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                _DashboardHeader(
                  onToggleTheme: () => _toggleTheme(context, ref),
                  onScanTap: () => context.push(RoutePaths.scanner),
                  onNotificationsTap: () =>
                      context.push(RoutePaths.notifications),
                ),
                const SizedBox(height: AppSpacing.lg),
                _BalanceHeroCard(
                  summary: summary,
                  onAddIncome: () =>
                      context.push('${RoutePaths.addTransaction}?type=income'),
                  onAddExpense: () =>
                      context.push('${RoutePaths.addTransaction}?type=expense'),
                ),
                const SizedBox(height: AppSpacing.lg),
                _BriefingCard(
                  hasTransactions:
                      (summary?.recentTransactions.isNotEmpty ?? false),
                  balancePaise: summary?.balancePaise ?? 0,
                  onOpenChat: () => context.go(RoutePaths.assistant),
                ),
                const SizedBox(height: AppSpacing.lg),
                _BentoProgressRow(
                  budgetSummary: budgetSummary,
                  goalsSummary: goalsSummary,
                  onBudgetTap: () => context.push(RoutePaths.budgets),
                  onGoalTap: () => context.push(RoutePaths.goals),
                ),
                const SizedBox(height: AppSpacing.lg),
                _RecentActivityCard(
                  transactionsAsync: summaryAsync.whenData(
                    (data) => data.recentTransactions,
                  ),
                  onSeeAll: () => context.go(RoutePaths.transactions),
                  onTransactionTap: (id) =>
                      context.push('${RoutePaths.addTransaction}?id=$id'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.onToggleTheme,
    required this.onScanTap,
    required this.onNotificationsTap,
  });

  final VoidCallback onToggleTheme;
  final VoidCallback onScanTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'FP',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onPrimary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome to', style: theme.textTheme.labelSmall),
              Text(
                AppConstants.appName,
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        _CircleIconButton(
          icon: Icons.contrast_rounded,
          tooltip: 'Toggle theme',
          onPressed: onToggleTheme,
        ),
        const SizedBox(width: AppSpacing.sm),
        Material(
          color: colorScheme.surfaceContainerLowest,
          shape: StadiumBorder(
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: InkWell(
            onTap: onScanTap,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    size: AppSpacing.iconXs,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Scan',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _CircleIconButton(
          icon: Icons.notifications_outlined,
          tooltip: 'Notifications',
          onPressed: onNotificationsTap,
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurfaceVariant,
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      icon: Icon(icon, size: AppSpacing.iconMd),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  const _BalanceHeroCard({
    required this.summary,
    required this.onAddIncome,
    required this.onAddExpense,
  });

  final DashboardSummary? summary;
  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const onHero = Colors.white;

    final balancePaise = summary?.balancePaise ?? 0;
    final netPaise = summary?.netPaise ?? 0;
    final accountCount = summary?.accountCount ?? 0;
    final series = summary?.monthlySeries ?? const <MonthlyCashflowPoint>[];
    final maxValue = series.fold<int>(
      0,
      (prev, item) => math.max(prev, math.max(item.inflowPaise, item.outflowPaise)),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: AppSpacing.borderRadiusHero,
        boxShadow: [
          BoxShadow(
            color: AppColors.heroStart.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Available Balance',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: onHero.withValues(alpha: 0.8),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: onHero.withValues(alpha: 0.14),
                  borderRadius: AppSpacing.borderRadiusPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: onHero,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      accountCount == 1 ? '1 Account' : '$accountCount Accounts',
                      style: theme.textTheme.labelSmall?.copyWith(color: onHero),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  MoneyFormatter.formatPaise(balancePaise),
                  style: AppTextStyles.tabular(
                    theme.textTheme.displaySmall!.copyWith(color: onHero),
                  ),
                ),
              ),
              Text(
                netPaise == 0
                    ? 'No change'
                    : MoneyFormatter.formatPaise(netPaise, showPlusSign: true),
                style: AppTextStyles.tabular(
                  theme.textTheme.labelMedium!.copyWith(
                    color:
                        AppColors.primaryContainerLight.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Cashflow (6 Months)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: onHero.withValues(alpha: 0.78),
                  ),
                ),
              ),
              Text(
                'Net ${MoneyFormatter.formatPaise(netPaise, showPlusSign: true)}',
                style: AppTextStyles.tabular(
                  theme.textTheme.labelSmall!.copyWith(color: onHero),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 54,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final point in series)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _MiniBar(
                              height: _barHeight(point.inflowPaise, maxValue),
                              color: onHero.withValues(alpha: 0.85),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _MiniBar(
                              height: _barHeight(point.outflowPaise, maxValue),
                              color: onHero.withValues(alpha: 0.35),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          point.monthLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: onHero.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: onHero.withValues(alpha: 0.16)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAddIncome,
                    style: FilledButton.styleFrom(
                      backgroundColor: onHero,
                      foregroundColor: AppColors.heroStart,
                      minimumSize: const Size(0, 42),
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 16),
                    label: const Text('Add income'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAddExpense,
                    style: FilledButton.styleFrom(
                      backgroundColor: onHero.withValues(alpha: 0.16),
                      foregroundColor: onHero,
                      minimumSize: const Size(0, 42),
                      padding:
                          const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    ),
                    icon: const Icon(Icons.remove_circle_outline, size: 16),
                    label: const Text('Add expense'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _barHeight(int value, int maxValue) {
    if (maxValue <= 0 || value <= 0) return 6;
    return (6 + (value / maxValue) * 30).clamp(6.0, 36.0);
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
    );
  }
}

class _BriefingCard extends StatelessWidget {
  const _BriefingCard({
    required this.hasTransactions,
    required this.balancePaise,
    required this.onOpenChat,
  });

  final bool hasTransactions;
  final int balancePaise;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'FinPilot Briefing',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: onOpenChat,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open chat',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: colorScheme.secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            hasTransactions
                ? 'Current net balance across recorded entries is ${MoneyFormatter.formatPaise(balancePaise)}. Connect Gemini later for personalized AI insights.'
                : 'Log your first transaction to track your real INR cashflow and balance here.',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _BentoProgressRow extends StatelessWidget {
  const _BentoProgressRow({
    required this.budgetSummary,
    required this.goalsSummary,
    required this.onBudgetTap,
    required this.onGoalTap,
  });

  final MonthlyBudgetSummary? budgetSummary;
  final GoalsSummary? goalsSummary;
  final VoidCallback onBudgetTap;
  final VoidCallback onGoalTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasBudget = (budgetSummary?.totalCapPaise ?? 0) > 0;
    final hasGoals = (goalsSummary?.totalTargetPaise ?? 0) > 0;

    return Row(
      children: [
        Expanded(
          child: _ProgressMetricCard(
            title: 'Budget used',
            percentLabel: '${budgetSummary?.percentUsed ?? 0}%',
            amount: MoneyFormatter.formatPaise(
              budgetSummary?.totalSpentPaise ?? 0,
              showDecimals: false,
            ),
            targetLabel: hasBudget
                ? 'of ${MoneyFormatter.formatPaise(budgetSummary!.totalCapPaise, showDecimals: false)}'
                : 'No budget set',
            progress: budgetSummary?.ratio ?? 0,
            color: (budgetSummary?.remainingPaise ?? 0) < 0
                ? colorScheme.error
                : colorScheme.primary,
            onTap: onBudgetTap,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _ProgressMetricCard(
            title: 'Savings goal',
            percentLabel: '${goalsSummary?.percentSaved ?? 0}%',
            amount: MoneyFormatter.formatPaise(
              goalsSummary?.totalSavedPaise ?? 0,
              showDecimals: false,
            ),
            targetLabel: hasGoals
                ? 'of ${MoneyFormatter.formatPaise(goalsSummary!.totalTargetPaise, showDecimals: false)}'
                : 'No goal set',
            progress: goalsSummary?.ratio ?? 0,
            color: colorScheme.secondary,
            onTap: onGoalTap,
          ),
        ),
      ],
    );
  }
}

class _ProgressMetricCard extends StatelessWidget {
  const _ProgressMetricCard({
    required this.title,
    required this.percentLabel,
    required this.amount,
    required this.targetLabel,
    required this.progress,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String percentLabel;
  final String amount;
  final String targetLabel;
  final double progress;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                percentLabel,
                style: AppTextStyles.tabular(
                  theme.textTheme.labelSmall!.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              ProgressRing(progress: progress, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      amount,
                      style: AppTextStyles.tabular(
                        theme.textTheme.titleMedium!,
                      ),
                    ),
                    Text(
                      targetLabel,
                      style: theme.textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({
    required this.transactionsAsync,
    required this.onSeeAll,
    required this.onTransactionTap,
  });

  final AsyncValue<List<TransactionEntity>> transactionsAsync;
  final VoidCallback onSeeAll;
  final ValueChanged<String> onTransactionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Recent activity',
            actionLabel: 'See all',
            onAction: onSeeAll,
          ),
          const SizedBox(height: AppSpacing.md),
          transactionsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'Could not load recent activity: $err',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xl,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: AppSpacing.iconLg,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'No recent activity yet',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Your latest income and expenses will appear here.',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    TransactionListTile(
                      icon: CategoryIcons.fromKey(items[i].categoryIconKey),
                      title: items[i].title,
                      subtitle:
                          '${items[i].categoryName} · ${DateFormatters.shortDate(items[i].occurredAt)}',
                      amount: MoneyFormatter.formatPaise(
                        items[i].isIncome
                            ? items[i].amountPaise
                            : -items[i].amountPaise,
                        showPlusSign: true,
                      ),
                      isIncome: items[i].isIncome,
                      onTap: () => onTransactionTap(items[i].id),
                    ),
                    if (i < items.length - 1) const Divider(height: 1),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
