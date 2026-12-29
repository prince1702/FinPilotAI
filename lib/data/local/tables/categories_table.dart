import 'package:drift/drift.dart';

import 'sync_columns.dart';

class CategoriesTable extends Table with SyncColumns {
  @override
  String get tableName => 'categories';

  TextColumn get name => text()();
  TextColumn get type => text()(); // 'expense' | 'income'
  TextColumn get iconKey => text()();
  IntColumn get colorHex => integer().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}
