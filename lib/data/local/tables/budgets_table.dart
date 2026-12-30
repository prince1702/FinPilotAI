import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'sync_columns.dart';

@TableIndex.sql(
  'CREATE UNIQUE INDEX budgets_active_local ON budgets '
  '(month_key, category_id) WHERE is_deleted = 0 AND owner_id IS NULL',
)
@TableIndex.sql(
  'CREATE UNIQUE INDEX budgets_active_owned ON budgets '
  '(owner_id, month_key, category_id) '
  'WHERE is_deleted = 0 AND owner_id IS NOT NULL',
)
class BudgetsTable extends Table with SyncColumns {
  @override
  String get tableName => 'budgets';

  TextColumn get categoryId => text().references(CategoriesTable, #id)();

  /// Monthly budget cap strictly stored in integer paise (`100` = ₹1.00).
  IntColumn get limitPaise => integer()();

  TextColumn get monthKey => text()(); // 'YYYY-MM'
}
