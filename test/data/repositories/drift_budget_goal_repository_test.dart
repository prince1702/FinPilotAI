import 'package:finpilot_ai/data/local/app_database.dart';
import 'package:finpilot_ai/data/repositories/drift_budget_repository.dart';
import 'package:finpilot_ai/data/repositories/drift_category_repository.dart';
import 'package:finpilot_ai/data/repositories/drift_goal_repository.dart';
import 'package:finpilot_ai/domain/entities/enums.dart';
import 'package:finpilot_ai/domain/repositories/budget_repository.dart';
import 'package:finpilot_ai/domain/repositories/goal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository categoryRepo;
  late DriftBudgetRepository budgetRepo;
  late DriftGoalRepository goalRepo;

  setUp(() {
    db = AppDatabase.inMemory();
    categoryRepo = DriftCategoryRepository(db);
    budgetRepo = DriftBudgetRepository(db);
    goalRepo = DriftGoalRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('Budget upsert, update, and soft delete work in integer paise',
      () async {
    final cats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);
    final catId = cats.first.id;

    final id1 = await budgetRepo.upsertBudget(
      UpsertBudgetInput(
        categoryId: catId,
        limitPaise: 500000,
        monthKey: '2026-12',
      ),
    );
    var list = await budgetRepo.watchBudgetsForMonth('2026-12').first;
    expect(list.length, 1);
    expect(list.first.limitPaise, 500000);

    // Upsert same category + month updates existing record
    final id2 = await budgetRepo.upsertBudget(
      UpsertBudgetInput(
        categoryId: catId,
        limitPaise: 750000,
        monthKey: '2026-12',
      ),
    );
    expect(id2, id1);

    list = await budgetRepo.watchBudgetsForMonth('2026-12').first;
    expect(list.length, 1);
    expect(list.first.limitPaise, 750000);

    // Soft delete
    await budgetRepo.deleteBudget(id1);
    list = await budgetRepo.watchBudgetsForMonth('2026-12').first;
    expect(list, isEmpty);

    final raw = await db.select(db.budgetsTable).get();
    expect(raw.first.isDeleted, isTrue);
    expect(raw.first.syncStatus, 'deleted');
  });

  test('Savings goal CRUD and integer-paise contributions work', () async {
    final id = await goalRepo.createGoal(
      const CreateGoalInput(
        title: 'Emergency Fund',
        targetPaise: 10000000,
      ),
    );

    var goals = await goalRepo.watchGoals().first;
    expect(goals.length, 1);
    expect(goals.first.savedPaise, 0);

    await goalRepo.addContribution(id, 250050);
    await goalRepo.addContribution(id, 149950);

    goals = await goalRepo.watchGoals().first;
    expect(goals.first.savedPaise, 400000); // exact integer addition

    await goalRepo.updateGoal(
      UpdateGoalInput(
        id: id,
        title: 'Emergency Reserve',
        targetPaise: 12000000,
      ),
    );
    goals = await goalRepo.watchGoals().first;
    expect(goals.first.title, 'Emergency Reserve');
    expect(goals.first.targetPaise, 12000000);

    await goalRepo.deleteGoal(id);
    goals = await goalRepo.watchGoals().first;
    expect(goals, isEmpty);

    final raw = await db.select(db.savingsGoalsTable).get();
    expect(raw.first.isDeleted, isTrue);
    expect(raw.first.syncStatus, 'deleted');
  });

  test('Concurrent budget upserts leave one active row', () async {
    const input = UpsertBudgetInput(
      categoryId: 'cat_exp_groceries',
      monthKey: '2026-12',
      limitPaise: 500000,
    );
    final ids = await Future.wait([
      budgetRepo.upsertBudget(input),
      DriftBudgetRepository(db).upsertBudget(input),
    ]);
    expect(ids[0], ids[1]);
    expect(
      await budgetRepo.watchBudgetsForMonth(input.monthKey).first,
      hasLength(1),
    );
    await budgetRepo.deleteBudget(ids[0]);
    expect(await budgetRepo.upsertBudget(input), ids[0]);
  });

  test('Editing goal details preserves concurrent contributions', () async {
    final id = await goalRepo.createGoal(
      const CreateGoalInput(title: 'Laptop', targetPaise: 100000),
    );
    final openedForEdit = (await goalRepo.watchGoals().first).single;
    await goalRepo.addContribution(id, 100);
    await Future.wait([
      goalRepo.addContribution(id, 250),
      goalRepo.updateGoal(
        UpdateGoalInput(
          id: openedForEdit.id,
          title: 'New laptop',
          targetPaise: 200000,
        ),
      ),
      goalRepo.addContribution(id, 525),
    ]);
    final goal = (await goalRepo.watchGoals().first).single;
    expect(goal.title, 'New laptop');
    expect(goal.targetPaise, 200000);
    expect(goal.savedPaise, 875);
  });

  test('rejects invalid non-positive budget limits and contributions',
      () async {
    final cats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);
    expect(
      () => budgetRepo.upsertBudget(
        UpsertBudgetInput(
          categoryId: cats.first.id,
          limitPaise: 0,
          monthKey: '2026-12',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );

    final goalId = await goalRepo.createGoal(
      const CreateGoalInput(title: 'Laptop', targetPaise: 5000000),
    );
    expect(
      () => goalRepo.addContribution(goalId, -100),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('rejects income category and malformed monthKey for budgets', () async {
    final incomeCats =
        await categoryRepo.getCategories(type: TransactionEntryType.income);
    final expenseCats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);

    expect(
      () => budgetRepo.upsertBudget(
        UpsertBudgetInput(
          categoryId: incomeCats.first.id,
          limitPaise: 500000,
          monthKey: '2026-12',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );

    expect(
      () => budgetRepo.upsertBudget(
        UpsertBudgetInput(
          categoryId: expenseCats.first.id,
          limitPaise: 500000,
          monthKey: '12-2026',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
