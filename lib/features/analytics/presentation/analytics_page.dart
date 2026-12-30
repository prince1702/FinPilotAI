import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import 'providers/analytics_providers.dart';

/// Analytics & Reports screen matching Stitch "7. Analytics & Reports"
/// (Emerald Cockpit), computed strictly in integer paise from Drift data.
class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});

  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage> {
  AnalyticsRange _selectedRange = AnalyticsRange.sixMonths;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summaryAsync = ref.watch(analyticsSummaryProvider(_selectedRange));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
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
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.md,
                AppSpacing.pageHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                SegmentedButton<AnalyticsRange>(
                  showSelectedIcon: false,
                  segments: [
                    for (final range in AnalyticsRange.values)
                      ButtonSegment(value: range, label: Text(range.label)),
                  ],
                  selected: {_selectedRange},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedRange = selection.first);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                summaryAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) =>
                      AppCard(child: Text('Unable to compute analytics: $err')),
                  data: (summary) {
                    final maxBar = summary.series.fold<int>(
                      0,
                      (prev, p) => math.max(
                        prev,
                        math.max(p.inflowPaise, p.outflowPaise),
                      ),
                    );

                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppCard(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Net savings rate',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${summary.savingsRatePercent.toStringAsFixed(1)}%',
                                      style: AppTextStyles.tabular(
                                        theme.textTheme.headlineMedium!,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      'Range: ${_selectedRange.label}',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppCard(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Avg monthly spend',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      MoneyFormatter.formatPaise(
                                        summary.avgMonthlySpendPaise,
                                        showDecimals: false,
                                      ),
                                      style: AppTextStyles.tabular(
                                        theme.textTheme.headlineMedium!,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      'In: ${MoneyFormatter.formatPaise(summary.inflowPaise, showDecimals: false)}',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Income vs. expenses',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  _LegendDot(
                                    color: colorScheme.primary,
                                    label: 'In',
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  _LegendDot(
                                    color: colorScheme.outlineVariant,
                                    label: 'Out',
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              LayoutBuilder(
                                builder: (context, constraints) => SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: SizedBox(
                                    width: (summary.series.length * 40.0).clamp(
                                      constraints.maxWidth,
                                      double.infinity,
                                    ),
                                    height: 110,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        for (final point in summary.series)
                                          Expanded(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  children: [
                                                    Container(
                                                      width: 10,
                                                      height: _barHeight(
                                                        point.inflowPaise,
                                                        maxBar,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            colorScheme.primary,
                                                        borderRadius:
                                                            const BorderRadius.vertical(
                                                              top:
                                                                  Radius.circular(
                                                                    3,
                                                                  ),
                                                            ),
                                                      ),
                                                    ),
                                                    const SizedBox(
                                                      width: AppSpacing.xs,
                                                    ),
                                                    Container(
                                                      width: 10,
                                                      height: _barHeight(
                                                        point.outflowPaise,
                                                        maxBar,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: colorScheme
                                                            .outlineVariant,
                                                        borderRadius:
                                                            const BorderRadius.vertical(
                                                              top:
                                                                  Radius.circular(
                                                                    3,
                                                                  ),
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(
                                                  height: AppSpacing.sm,
                                                ),
                                                Text(
                                                  point.label,
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Spending breakdown',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              if (summary.breakdown.isEmpty)
                                Text(
                                  'Category distribution will appear here after expenses are recorded.',
                                  style: theme.textTheme.bodyMedium,
                                )
                              else
                                for (
                                  var i = 0;
                                  i < summary.breakdown.length;
                                  i++
                                ) ...[
                                  _BreakdownRow(item: summary.breakdown[i]),
                                  if (i < summary.breakdown.length - 1)
                                    const SizedBox(height: AppSpacing.md),
                                ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _barHeight(int value, int maxValue) {
    if (maxValue <= 0 || value <= 0) return 8;
    return (8 + (value / maxValue) * 76).clamp(8.0, 84.0);
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.item});

  final CategoryBreakdownItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              CategoryIcons.fromKey(item.iconKey),
              size: AppSpacing.iconSm,
              color: colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(item.categoryName, style: theme.textTheme.labelLarge),
            ),
            Text(
              '${MoneyFormatter.formatPaise(item.amountPaise, showDecimals: false)} · ${item.percent}%',
              style: AppTextStyles.tabular(theme.textTheme.labelSmall!),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: AppSpacing.borderRadiusPill,
          child: LinearProgressIndicator(
            value: (item.percent / 100).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: colorScheme.surfaceContainer,
            color: colorScheme.secondary,
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
