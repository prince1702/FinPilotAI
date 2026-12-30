import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/budgets_table.dart';
import 'tables/categories_table.dart';
import 'tables/savings_goals_table.dart';
import 'tables/transactions_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    CategoriesTable,
    TransactionsTable,
    BudgetsTable,
    SavingsGoalsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  /// Creates a fast isolated in-memory database for unit and widget tests.
  factory AppDatabase.inMemory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_transactions_occurred_at '
        'ON transactions (occurred_at DESC);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_budgets_month_category '
        'ON budgets (month_key, category_id);',
      );
      await _seedDefaultCategories();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await transaction(() async {
          final duplicate = await customSelect(
            'SELECT 1 FROM budgets WHERE is_deleted = 0 '
            'GROUP BY owner_id, month_key, category_id '
            'HAVING COUNT(*) > 1 LIMIT 1',
          ).getSingleOrNull();
          if (duplicate != null) {
            throw StateError(
              'Budget migration requires resolving duplicate active '
              'budgets. Existing data was preserved.',
            );
          }
          await m.createIndex(budgetsActiveLocal);
          await m.createIndex(budgetsActiveOwned);
        });
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  /// Seeds neutral category taxonomy only — zero fake financial records.
  Future<void> _seedDefaultCategories() async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final defaults = [
      // Expense taxonomy
      ('cat_exp_groceries', 'Groceries', 'expense', 'shopping_cart'),
      ('cat_exp_dining', 'Dining', 'expense', 'restaurant'),
      ('cat_exp_transit', 'Transit', 'expense', 'directions_car'),
      ('cat_exp_utilities', 'Utilities', 'expense', 'bolt'),
      ('cat_exp_housing', 'Housing', 'expense', 'home'),
      ('cat_exp_shopping', 'Shopping', 'expense', 'shopping_bag'),
      ('cat_exp_health', 'Health', 'expense', 'medical_services'),
      ('cat_exp_other', 'Other', 'expense', 'category'),
      // Income taxonomy
      ('cat_inc_salary', 'Salary', 'income', 'account_balance'),
      ('cat_inc_freelance', 'Freelance', 'income', 'work'),
      ('cat_inc_bonus', 'Bonus', 'income', 'card_giftcard'),
      ('cat_inc_investment', 'Investment', 'income', 'trending_up'),
      ('cat_inc_other', 'Other', 'income', 'category'),
    ];

    await batch((b) {
      b.insertAll(
        categoriesTable,
        [
          for (final (id, name, type, iconKey) in defaults)
            CategoriesTableCompanion.insert(
              id: id,
              name: name,
              type: type,
              iconKey: iconKey,
              isDefault: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'finpilot_ai_db');
  }
}
