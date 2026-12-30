import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/calendar_day_provider.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';

enum AnalyticsRange {
  oneMonth('1M', 1),
  threeMonths('3M', 3),
  sixMonths('6M', 6),
  oneYear('1Y', 12);

  const AnalyticsRange(this.label, this.months);
  final String label;
  final int months;
}

class AnalyticsBarPoint {
  const AnalyticsBarPoint({
    required this.label,
    required this.inflowPaise,
    required this.outflowPaise,
  });

  final String label;
  final int inflowPaise;
  final int outflowPaise;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.categoryName,
    required this.iconKey,
    required this.amountPaise,
    required this.percent,
  });

  final String categoryName;
  final String iconKey;
  final int amountPaise;
  final int percent;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.range,
    required this.inflowPaise,
    required this.outflowPaise,
    required this.avgMonthlySpendPaise,
    required this.savingsRatePercent,
    required this.series,
    required this.breakdown,
  });

  final AnalyticsRange range;
  final int inflowPaise;
  final int outflowPaise;
  final int avgMonthlySpendPaise;
  final double savingsRatePercent;
  final List<AnalyticsBarPoint> series;
  final List<CategoryBreakdownItem> breakdown;
}

final analyticsSummaryProvider = Provider.autoDispose
    .family<AsyncValue<AnalyticsSummary>, AnalyticsRange>((ref, range) {
  final asyncTransactions = ref.watch(actualTransactionsProvider);
  final now = ref.watch(calendarDayProvider);

  return asyncTransactions.whenData((transactions) {
    final buckets = <String, ({int inflow, int outflow})>{};
    final order = <({String key, String label})>[];

    final cutoff = DateTime(now.year, now.month - (range.months - 1), 1);

    for (var i = range.months - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final key = DateFormatters.monthKey(date);
      order.add((key: key, label: DateFormatters.shortMonth(date.month)));
      buckets[key] = (inflow: 0, outflow: 0);
    }

    var totalInflow = 0;
    var totalOutflow = 0;
    final categoryTotals = <String, ({String name, String iconKey, int amount})>{};

    for (final tx in transactions) {
      if (tx.occurredAt.isBefore(cutoff)) continue;

      if (tx.isIncome) {
        totalInflow += tx.amountPaise;
      } else {
        totalOutflow += tx.amountPaise;
        final existing = categoryTotals[tx.categoryId];
        categoryTotals[tx.categoryId] = (
          name: tx.categoryName,
          iconKey: tx.categoryIconKey,
          amount: (existing?.amount ?? 0) + tx.amountPaise,
        );
      }

      final key = DateFormatters.monthKey(tx.occurredAt);
      final current = buckets[key];
      if (current != null) {
        buckets[key] = tx.isIncome
            ? (inflow: current.inflow + tx.amountPaise, outflow: current.outflow)
            : (inflow: current.inflow, outflow: current.outflow + tx.amountPaise);
      }
    }

    final savingsRate = totalInflow <= 0
        ? 0.0
        : (((totalInflow - totalOutflow) * 1000) ~/ totalInflow) / 10.0;
    final avgMonthlySpend = totalOutflow ~/ range.months;

    final sortedCategories = categoryTotals.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final breakdown = [
      for (final item in sortedCategories)
        CategoryBreakdownItem(
          categoryName: item.name,
          iconKey: item.iconKey,
          amountPaise: item.amount,
          percent: totalOutflow <= 0 ? 0 : (item.amount * 100) ~/ totalOutflow,
        ),
    ];

    final series = [
      for (final m in order)
        AnalyticsBarPoint(
          label: m.label,
          inflowPaise: buckets[m.key]!.inflow,
          outflowPaise: buckets[m.key]!.outflow,
        ),
    ];

    return AnalyticsSummary(
      range: range,
      inflowPaise: totalInflow,
      outflowPaise: totalOutflow,
      avgMonthlySpendPaise: avgMonthlySpend,
      savingsRatePercent: savingsRate,
      series: series,
      breakdown: breakdown,
    );
  });
});
