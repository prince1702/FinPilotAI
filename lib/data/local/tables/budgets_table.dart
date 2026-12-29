import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'sync_columns.dart';

class BudgetsTable extends Table with SyncColumns {
  @override
  String get tableName => 'budgets';

  TextColumn get categoryId => text().references(CategoriesTable, #id)();

  /// Monthly budget cap strictly stored in integer paise (`100` = ₹1.00).
  IntColumn get limitPaise => integer()();

  TextColumn get monthKey => text()(); // 'YYYY-MM'
}
