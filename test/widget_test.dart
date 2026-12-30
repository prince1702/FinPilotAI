import 'dart:async';

import 'package:finpilot_ai/app/app.dart';
import 'package:finpilot_ai/core/providers/calendar_day_provider.dart';
import 'package:finpilot_ai/data/providers/database_providers.dart';
import 'package:finpilot_ai/domain/entities/budget_entity.dart';
import 'package:finpilot_ai/domain/entities/category_entity.dart';
import 'package:finpilot_ai/domain/entities/enums.dart';
import 'package:finpilot_ai/domain/entities/savings_goal_entity.dart';
import 'package:finpilot_ai/domain/entities/transaction_entity.dart';
import 'package:finpilot_ai/domain/repositories/budget_repository.dart';
import 'package:finpilot_ai/domain/repositories/category_repository.dart';
import 'package:finpilot_ai/domain/repositories/goal_repository.dart';
import 'package:finpilot_ai/domain/repositories/transaction_repository.dart';
import 'package:finpilot_ai/features/analytics/presentation/providers/analytics_providers.dart';
import 'package:finpilot_ai/features/budgets/presentation/providers/budget_providers.dart';
import 'package:finpilot_ai/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:finpilot_ai/features/transactions/presentation/providers/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeCategoryRepository implements CategoryRepository {
  final _categories = <CategoryEntity>[
    CategoryEntity(
      id: 'cat_exp_groceries',
      name: 'Groceries',
      type: TransactionEntryType.expense,
      iconKey: 'shopping_cart',
      isDefault: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    CategoryEntity(
      id: 'cat_inc_salary',
      name: 'Salary',
      type: TransactionEntryType.income,
      iconKey: 'account_balance',
      isDefault: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
  ];

  @override
  Future<List<CategoryEntity>> getCategories({TransactionEntryType? type}) async {
    if (type == null) return _categories;
    return _categories.where((c) => c.type == type).toList();
  }

  @override
  Stream<List<CategoryEntity>> watchCategories({TransactionEntryType? type}) {
    final filtered = type == null
        ? _categories
        : _categories.where((c) => c.type == type).toList();
    return Stream.value(filtered);
  }
}

class _FakeTransactionRepository implements TransactionRepository {
  final _items = <TransactionEntity>[];
  final _controller = StreamController<List<TransactionEntity>>.broadcast();
  int _nextId = 1;

  void dispose() => _controller.close();

  void _emit() {
    final visible = _items.where((t) => !t.isDeleted).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    _controller.add(visible);
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() async* {
    yield _items.where((t) => !t.isDeleted).toList();
    yield* _controller.stream;
  }

  @override
  Future<TransactionEntity?> getTransactionById(String id) async {
    for (final tx in _items) {
      if (tx.id == id && !tx.isDeleted) return tx;
    }
    return null;
  }

  @override
  Future<String> createTransaction(CreateTransactionInput input) async {
    final now = DateTime.now();
    final id = 'tx_${_nextId++}';
    _items.add(
      TransactionEntity(
        id: id,
        title: input.title,
        amountPaise: input.amountPaise,
        type: input.type,
        categoryId: input.categoryId,
        categoryName: input.type == TransactionEntryType.income
            ? 'Salary'
            : 'Groceries',
        categoryIconKey: input.type == TransactionEntryType.income
            ? 'account_balance'
            : 'shopping_cart',
        accountName: input.accountName,
        status: input.status,
        note: input.note,
        occurredAt: input.occurredAt,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _emit();
    return id;
  }

  @override
  Future<void> updateTransaction(UpdateTransactionInput input) async {
    final idx = _items.indexWhere((t) => t.id == input.id);
    if (idx == -1) return;
    final old = _items[idx];
    _items[idx] = TransactionEntity(
      id: old.id,
      title: input.title,
      amountPaise: input.amountPaise,
      type: input.type,
      categoryId: input.categoryId,
      categoryName: old.categoryName,
      categoryIconKey: old.categoryIconKey,
      accountName: input.accountName,
      status: input.status,
      note: input.note,
      occurredAt: input.occurredAt,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final idx = _items.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final old = _items[idx];
    _items[idx] = TransactionEntity(
      id: old.id,
      title: old.title,
      amountPaise: old.amountPaise,
      type: old.type,
      categoryId: old.categoryId,
      categoryName: old.categoryName,
      categoryIconKey: old.categoryIconKey,
      accountName: old.accountName,
      status: old.status,
      note: old.note,
      occurredAt: old.occurredAt,
      isDeleted: true,
      syncStatus: SyncStatus.deleted,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _emit();
  }
}

class _FakeBudgetRepository implements BudgetRepository {
  final _items = <BudgetEntity>[];
  final _controller = StreamController<List<BudgetEntity>>.broadcast();
  int _nextId = 1;

  @override
  Stream<List<BudgetEntity>> watchBudgetsForMonth(String monthKey) async* {
    yield _items
        .where((b) => !b.isDeleted && b.monthKey == monthKey)
        .toList();
    yield* _controller.stream.map(
      (list) => list
          .where((b) => !b.isDeleted && b.monthKey == monthKey)
          .toList(),
    );
  }

  @override
  Future<String> upsertBudget(UpsertBudgetInput input) async {
    final now = DateTime.now();
    final idx = _items.indexWhere(
      (b) => b.categoryId == input.categoryId && b.monthKey == input.monthKey,
    );
    if (idx != -1) {
      final old = _items[idx];
      _items[idx] = BudgetEntity(
        id: old.id,
        categoryId: old.categoryId,
        categoryName: old.categoryName,
        categoryIconKey: old.categoryIconKey,
        limitPaise: input.limitPaise,
        monthKey: old.monthKey,
        createdAt: old.createdAt,
        updatedAt: now,
      );
      _controller.add(List.of(_items));
      return old.id;
    }
    final id = 'bud_${_nextId++}';
    _items.add(
      BudgetEntity(
        id: id,
        categoryId: input.categoryId,
        categoryName: 'Groceries',
        categoryIconKey: 'shopping_cart',
        limitPaise: input.limitPaise,
        monthKey: input.monthKey,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _controller.add(List.of(_items));
    return id;
  }

  @override
  Future<void> deleteBudget(String id) async {
    _items.removeWhere((b) => b.id == id);
    _controller.add(List.of(_items));
  }
}

class _FakeGoalRepository implements GoalRepository {
  final _items = <SavingsGoalEntity>[];
  final _controller = StreamController<List<SavingsGoalEntity>>.broadcast();
  int _nextId = 1;

  @override
  Stream<List<SavingsGoalEntity>> watchGoals() async* {
    yield _items.where((g) => !g.isDeleted).toList();
    yield* _controller.stream.map(
      (list) => list.where((g) => !g.isDeleted).toList(),
    );
  }

  @override
  Future<String> createGoal(CreateGoalInput input) async {
    final now = DateTime.now();
    final id = 'goal_${_nextId++}';
    _items.add(
      SavingsGoalEntity(
        id: id,
        title: input.title,
        targetPaise: input.targetPaise,
        savedPaise: input.savedPaise,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _controller.add(List.of(_items));
    return id;
  }

  @override
  Future<void> updateGoal(UpdateGoalInput input) async {
    final idx = _items.indexWhere((g) => g.id == input.id);
    if (idx == -1) return;
    final old = _items[idx];
    _items[idx] = SavingsGoalEntity(
      id: old.id,
      title: input.title,
      targetPaise: input.targetPaise,
      savedPaise: old.savedPaise,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _controller.add(List.of(_items));
  }

  @override
  Future<void> addContribution(String id, int amountPaise) async {
    final idx = _items.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    final old = _items[idx];
    _items[idx] = SavingsGoalEntity(
      id: old.id,
      title: old.title,
      targetPaise: old.targetPaise,
      savedPaise: old.savedPaise + amountPaise,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _controller.add(List.of(_items));
  }

  @override
  Future<void> deleteGoal(String id) async {
    _items.removeWhere((g) => g.id == id);
    _controller.add(List.of(_items));
  }
}

ProviderScope _testScope(
  _FakeTransactionRepository txRepo, {
  _FakeBudgetRepository? budgetRepo,
  _FakeGoalRepository? goalRepo,
}) {
  return ProviderScope(
    overrides: [
      categoryRepositoryProvider.overrideWithValue(_FakeCategoryRepository()),
      transactionRepositoryProvider.overrideWithValue(txRepo),
      budgetRepositoryProvider
          .overrideWithValue(budgetRepo ?? _FakeBudgetRepository()),
      goalRepositoryProvider
          .overrideWithValue(goalRepo ?? _FakeGoalRepository()),
    ],
    child: const FinPilotApp(),
  );
}

void main() {
  testWidgets(
    'Actuals exclude pending and future dates and roll over at midnight',
    (tester) async {
      var now = DateTime(2026, 12, 31, 23, 59, 59);
      final txRepo = _FakeTransactionRepository();
      final budgetRepo = _FakeBudgetRepository();

      Future<void> addEntry(
        String title,
        DateTime date,
        int paise, {
        TransactionEntryType type = TransactionEntryType.expense,
        TransactionStatus status = TransactionStatus.completed,
      }) async {
        await txRepo.createTransaction(
          CreateTransactionInput(
            title: title,
            amountPaise: paise,
            type: type,
            categoryId: type == TransactionEntryType.income
                ? 'cat_inc_salary'
                : 'cat_exp_groceries',
            accountName: 'Cash',
            occurredAt: date,
            status: status,
          ),
        );
      }

      await addEntry('Before range', DateTime(2025, 12, 31, 23, 59, 59), 99);
      await addEntry('First bucket', DateTime(2026, 1, 1), 200);
      await addEntry('Today', now, 100);
      await addEntry('Income', now, 1000, type: TransactionEntryType.income);
      await addEntry(
        'Pending expense',
        now,
        900,
        status: TransactionStatus.pending,
      );
      await addEntry(
        'Pending income',
        now,
        800,
        type: TransactionEntryType.income,
        status: TransactionStatus.pending,
      );
      await addEntry('Tomorrow', DateTime(2027, 1, 1), 300);
      for (final month in ['2026-12', '2027-01']) {
        await budgetRepo.upsertBudget(
          UpsertBudgetInput(
            categoryId: 'cat_exp_groceries',
            monthKey: month,
            limitPaise: 1000,
          ),
        );
      }

      late TransactionSummary transactions;
      DashboardSummary? dashboard;
      MonthlyBudgetSummary? budget;
      AnalyticsSummary? analytics;
      List<TransactionEntity>? history;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localClockProvider.overrideWithValue(() => now),
            transactionRepositoryProvider.overrideWithValue(txRepo),
            budgetRepositoryProvider.overrideWithValue(budgetRepo),
          ],
          child: Consumer(
            builder: (context, ref, child) {
              transactions = ref.watch(transactionSummaryProvider);
              history = ref.watch(transactionsStreamProvider).value;
              dashboard = ref.watch(dashboardSummaryProvider).value;
              budget = ref.watch(currentMonthBudgetSummaryProvider).value;
              analytics = ref
                  .watch(analyticsSummaryProvider(AnalyticsRange.oneYear))
                  .value;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        history!.where((tx) => tx.status == TransactionStatus.pending),
        hasLength(2),
      );
      expect(transactions.inflowPaise, 1000);
      expect(transactions.outflowPaise, 399);
      expect(dashboard!.balancePaise, 601);
      expect(budget!.monthKey, '2026-12');
      expect(budget!.totalSpentPaise, 100);
      expect(analytics!.inflowPaise, 1000);
      expect(analytics!.outflowPaise, 300);
      expect(analytics!.series, hasLength(12));
      expect(analytics!.series.first.label, 'Jan');
      expect(analytics!.series.first.outflowPaise, 200);
      expect(analytics!.series.last.outflowPaise, 100);
      expect(
        analytics!.series.fold(0, (sum, point) => sum + point.outflowPaise),
        analytics!.outflowPaise,
      );

      now = DateTime(2027, 1, 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(budget!.monthKey, '2027-01');
      expect(budget!.totalSpentPaise, 300);
      expect(analytics!.series.last.label, 'Jan');
      expect(analytics!.series.last.outflowPaise, 300);
      expect(dashboard!.balancePaise, 301);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('App boots on Emerald Cockpit Dashboard and switches all 5 tabs',
      (WidgetTester tester) async {
    final txRepo = _FakeTransactionRepository();
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    await tester.pumpWidget(_testScope(txRepo));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Available Balance'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);
    expect(find.text('FinPilot Briefing'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recent activity'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent activity'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.text('Inflow'), findsOneWidget);
    expect(find.text('Outflow'), findsOneWidget);

    await tester.tap(find.text('AI Pilot'));
    await tester.pumpAndSettle();
    expect(find.text('AI Pilot is ready to connect'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Income vs. expenses'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);
  });

  testWidgets('Create, Edit, and Delete transaction updates Dashboard live',
      (WidgetTester tester) async {
    final txRepo = _FakeTransactionRepository();
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    await tester.pumpWidget(_testScope(txRepo));
    await tester.pumpAndSettle();

    // Add income via Hero card button
    await tester.tap(find.text('Add income'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount (INR)'),
      '1000.50',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Source'),
      'Monthly Salary',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save income'));
    await tester.pumpAndSettle();

    // Dashboard updates balance immediately in INR
    expect(find.text('₹1,000.50'), findsOneWidget);
    expect(find.text('1 Account'), findsOneWidget);

    // Open Activity tab and verify transaction row appears
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Salary'), findsOneWidget);
    expect(find.text('+₹1,000.50'), findsNWidgets(2));

    // Open details bottom sheet -> Edit
    await tester.tap(find.text('Monthly Salary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount (INR)'),
      '1250.25',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update transaction'));
    await tester.pumpAndSettle();

    expect(find.text('+₹1,250.25'), findsNWidgets(2));

    // Delete with confirmation dialog
    await tester.tap(find.text('Monthly Salary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('No transactions yet'), findsOneWidget);
  });

  testWidgets('Appearance selector updates MaterialApp themeMode immediately',
      (WidgetTester tester) async {
    final txRepo = _FakeTransactionRepository();
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

    await tester.pumpWidget(_testScope(txRepo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    var materialApp =
        tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    expect(materialApp.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    expect(materialApp.themeMode, ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    expect(materialApp.themeMode, ThemeMode.system);
  });

  testWidgets('Budgets, Goals, and Analytics reflect real paise data',
      (WidgetTester tester) async {
    final txRepo = _FakeTransactionRepository();
    final budgetRepo = _FakeBudgetRepository();
    final goalRepo = _FakeGoalRepository();

    await txRepo.createTransaction(
      CreateTransactionInput(
        title: 'Supermarket',
        amountPaise: 250000, // ₹2,500.00
        type: TransactionEntryType.expense,
        categoryId: 'cat_exp_groceries',
        accountName: 'Cash',
        occurredAt: DateTime.now(),
      ),
    );
    await txRepo.createTransaction(
      CreateTransactionInput(
        title: 'Salary',
        amountPaise: 1000000, // ₹10,000.00
        type: TransactionEntryType.income,
        categoryId: 'cat_inc_salary',
        accountName: 'Checking',
        occurredAt: DateTime.now(),
      ),
    );

    final now = DateTime.now();
    final monthKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    await budgetRepo.upsertBudget(
      UpsertBudgetInput(
        categoryId: 'cat_exp_groceries',
        limitPaise: 500000, // ₹5,000 cap -> 50% used
        monthKey: monthKey,
      ),
    );

    final goalId = await goalRepo.createGoal(
      const CreateGoalInput(
        title: 'Emergency Fund',
        targetPaise: 1000000, // ₹10,000 target
      ),
    );
    await goalRepo.addContribution(goalId, 250000); // ₹2,500 saved -> 25%

    await tester.pumpWidget(
      _testScope(txRepo, budgetRepo: budgetRepo, goalRepo: goalRepo),
    );
    await tester.pumpAndSettle();

    // Dashboard rings reflect 50% budget used & 25% savings goal
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('of ₹5,000'), findsOneWidget);
    expect(find.text('of ₹10,000'), findsOneWidget);

    // Analytics tab shows real 75.0% savings rate and Groceries breakdown
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('75.0%'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1Y'));
    await tester.pumpAndSettle();
    final chart = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal &&
          widget.child is SizedBox,
    );
    expect(chart, findsOneWidget);
    expect(
      find.descendant(of: chart, matching: find.byType(Text)),
      findsNWidgets(12),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Create Budget dialog validates, prevents duplicates, and saves',
      (WidgetTester tester) async {
    final txRepo = _FakeTransactionRepository();
    final budgetRepo = _FakeBudgetRepository();
    final goalRepo = _FakeGoalRepository();

    await txRepo.createTransaction(
      CreateTransactionInput(
        title: 'Market',
        amountPaise: 150000, // ₹1,500
        type: TransactionEntryType.expense,
        categoryId: 'cat_exp_groceries',
        accountName: 'Cash',
        occurredAt: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      _testScope(txRepo, budgetRepo: budgetRepo, goalRepo: goalRepo),
    );
    await tester.pumpAndSettle();

    // Navigate to Budgets via Dashboard bento card
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget used'));
    await tester.pumpAndSettle();
    expect(find.text('No category budgets yet'), findsOneWidget);

    // Open Create budget dialog
    await tester.tap(find.byTooltip('Create budget'));
    await tester.pumpAndSettle();

    // 1. Submit empty form -> inline validation errors, dialog stays open
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Select an expense category'), findsOneWidget);
    expect(find.text('Enter a limit greater than ₹0'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);

    // 2. Select Groceries with empty amount -> amount error only
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a limit greater than ₹0'), findsOneWidget);

    // 3. Enter valid ₹5,000 limit and Save -> success snackbar & live math
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly limit (INR)'),
      '5000',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Budget created successfully.'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('30% used'), findsOneWidget);
    expect(find.text('₹1,500 spent'), findsOneWidget);
    expect(find.text('₹5,000 total cap'), findsOneWidget);
    expect(find.text('₹3,500'), findsOneWidget);

    // 4. Attempting duplicate budget for Groceries same month is blocked
    await tester.tap(find.byTooltip('Create budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly limit (INR)'),
      '6000',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Budget already exists for this month'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
