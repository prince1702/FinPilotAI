import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'sync_columns.dart';

class TransactionsTable extends Table with SyncColumns {
  @override
  String get tableName => 'transactions';

  TextColumn get title => text()();

  /// Monetary value strictly stored in integer paise (`100` = ₹1.00).
  IntColumn get amountPaise => integer()();

  TextColumn get type => text()(); // 'expense' | 'income'
  TextColumn get categoryId => text().references(CategoriesTable, #id)();
  TextColumn get accountName => text()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get note => text().nullable()();
  IntColumn get occurredAt => integer()(); // UTC epoch milliseconds
}
