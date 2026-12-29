import '../entities/budget_entity.dart';

class UpsertBudgetInput {
  const UpsertBudgetInput({
    required this.categoryId,
    required this.limitPaise,
    required this.monthKey,
  });

  final String categoryId;
  final int limitPaise;
  final String monthKey;
}

abstract interface class BudgetRepository {
  Stream<List<BudgetEntity>> watchBudgetsForMonth(String monthKey);
  Future<String> upsertBudget(UpsertBudgetInput input);
  Future<void> deleteBudget(String id);
}
