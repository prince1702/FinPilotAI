import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/calendar_day_provider.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../data/providers/database_providers.dart';
import '../../../../domain/entities/budget_entity.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../../domain/repositories/budget_repository.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';

/// Current active month key (`YYYY-MM`).
final currentMonthKeyProvider = Provider.autoDispose<String>((ref) {
  return DateFormatters.monthKey(ref.watch(calendarDayProvider));
});

final budgetsStreamProvider = StreamProvider.autoDispose
    .family<List<BudgetEntity>, String>((ref, monthKey) {
  return ref.watch(budgetRepositoryProvider).watchBudgetsForMonth(monthKey);
});

class BudgetProgressItem {
  const BudgetProgressItem({
    required this.budget,
    required this.spentPaise,
  });

  final BudgetEntity budget;
  final int spentPaise;

  int get remainingPaise => budget.limitPaise - spentPaise;
  bool get isOverBudget => spentPaise > budget.limitPaise;
  double get ratio =>
      budget.limitPaise <= 0 ? 0 : (spentPaise / budget.limitPaise).clamp(0, 1);
  int get percentUsed =>
      budget.limitPaise <= 0 ? 0 : ((spentPaise * 100) ~/ budget.limitPaise);
}

class MonthlyBudgetSummary {
  const MonthlyBudgetSummary({
    required this.monthKey,
    required this.items,
    required this.totalCapPaise,
    required this.totalSpentPaise,
  });

  final String monthKey;
  final List<BudgetProgressItem> items;
  final int totalCapPaise;
  final int totalSpentPaise;

  int get remainingPaise => totalCapPaise - totalSpentPaise;
  double get ratio =>
      totalCapPaise <= 0 ? 0 : (totalSpentPaise / totalCapPaise).clamp(0, 1);
  int get percentUsed =>
      totalCapPaise <= 0 ? 0 : ((totalSpentPaise * 100) ~/ totalCapPaise);
}

final currentMonthBudgetSummaryProvider =
    Provider.autoDispose<AsyncValue<MonthlyBudgetSummary>>((ref) {
  final monthKey = ref.watch(currentMonthKeyProvider);
  final budgetsAsync = ref.watch(budgetsStreamProvider(monthKey));
  final transactionsAsync = ref.watch(actualTransactionsProvider);

  if (budgetsAsync.hasError) {
    return AsyncError(budgetsAsync.error!, budgetsAsync.stackTrace!);
  }
  if (transactionsAsync.hasError) {
    return AsyncError(transactionsAsync.error!, transactionsAsync.stackTrace!);
  }
  if ((budgetsAsync.isLoading && !budgetsAsync.hasValue) ||
      (transactionsAsync.isLoading && !transactionsAsync.hasValue)) {
    return const AsyncLoading();
  }

  final budgets = budgetsAsync.value ?? const <BudgetEntity>[];
  final transactions =
      transactionsAsync.value ?? const <TransactionEntity>[];

  final spentByCategory = <String, int>{};
  for (final tx in transactions) {
    if (tx.isIncome) continue;
    if (DateFormatters.monthKey(tx.occurredAt) != monthKey) continue;
    spentByCategory[tx.categoryId] =
        (spentByCategory[tx.categoryId] ?? 0) + tx.amountPaise;
  }

  var totalCap = 0;
  var totalSpent = 0;
  final items = <BudgetProgressItem>[];
  for (final budget in budgets) {
    final spent = spentByCategory[budget.categoryId] ?? 0;
    totalCap += budget.limitPaise;
    totalSpent += spent;
    items.add(BudgetProgressItem(budget: budget, spentPaise: spent));
  }

  return AsyncData(
    MonthlyBudgetSummary(
      monthKey: monthKey,
      items: items,
      totalCapPaise: totalCap,
      totalSpentPaise: totalSpent,
    ),
  );
});

class BudgetController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String> upsert(UpsertBudgetInput input) async {
    state = const AsyncLoading();
    try {
      final id = await ref.read(budgetRepositoryProvider).upsertBudget(input);
      state = const AsyncData(null);
      return id;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(budgetRepositoryProvider).deleteBudget(id);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final budgetControllerProvider = AsyncNotifierProvider<BudgetController, void>(
  BudgetController.new,
);
