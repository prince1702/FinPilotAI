import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/calendar_day_provider.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';

class MonthlyCashflowPoint {
  const MonthlyCashflowPoint({
    required this.monthLabel,
    required this.inflowPaise,
    required this.outflowPaise,
  });

  final String monthLabel;
  final int inflowPaise;
  final int outflowPaise;
}

class DashboardSummary {
  const DashboardSummary({
    required this.balancePaise,
    required this.inflowPaise,
    required this.outflowPaise,
    required this.accountCount,
    required this.recentTransactions,
    required this.monthlySeries,
  });

  final int balancePaise;
  final int inflowPaise;
  final int outflowPaise;
  final int accountCount;
  final List<TransactionEntity> recentTransactions;
  final List<MonthlyCashflowPoint> monthlySeries;

  int get netPaise => inflowPaise - outflowPaise;
}

/// Computes live Dashboard metrics strictly in integer paise from Drift.
final dashboardSummaryProvider =
    Provider.autoDispose<AsyncValue<DashboardSummary>>((ref) {
  final asyncTransactions = ref.watch(actualTransactionsProvider);
  final history = ref.watch(transactionsStreamProvider);
  final now = ref.watch(calendarDayProvider);

  return asyncTransactions.whenData((transactions) {
    var inflow = 0;
    var outflow = 0;
    final accounts = <String>{};

    final monthBuckets = <String, ({int inflow, int outflow})>{};
    final monthOrder = <({String key, String label})>[];

    for (var i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final key = DateFormatters.monthKey(date);
      monthOrder.add((key: key, label: DateFormatters.shortMonth(date.month)));
      monthBuckets[key] = (inflow: 0, outflow: 0);
    }

    for (final tx in transactions) {
      if (tx.isIncome) {
        inflow += tx.amountPaise;
      } else {
        outflow += tx.amountPaise;
      }
      if (tx.accountName.isNotEmpty) {
        accounts.add(tx.accountName);
      }
      final key = DateFormatters.monthKey(tx.occurredAt);
      final current = monthBuckets[key];
      if (current != null) {
        monthBuckets[key] = tx.isIncome
            ? (inflow: current.inflow + tx.amountPaise, outflow: current.outflow)
            : (inflow: current.inflow, outflow: current.outflow + tx.amountPaise);
      }
    }

    final series = [
      for (final m in monthOrder)
        MonthlyCashflowPoint(
          monthLabel: m.label,
          inflowPaise: monthBuckets[m.key]!.inflow,
          outflowPaise: monthBuckets[m.key]!.outflow,
        ),
    ];

    return DashboardSummary(
      balancePaise: inflow - outflow,
      inflowPaise: inflow,
      outflowPaise: outflow,
      accountCount: accounts.length,
      recentTransactions: (history.value ?? const <TransactionEntity>[])
            .take(3)
            .toList(),
      monthlySeries: series,
    );
  });
});
