import 'package:drift/drift.dart';

import 'sync_columns.dart';

class SavingsGoalsTable extends Table with SyncColumns {
  @override
  String get tableName => 'savings_goals';

  TextColumn get title => text()();

  /// Goal target strictly stored in integer paise (`100` = ₹1.00).
  IntColumn get targetPaise => integer()();

  /// Saved progress strictly stored in integer paise (`100` = ₹1.00).
  IntColumn get savedPaise => integer().withDefault(const Constant(0))();

  IntColumn get targetDate => integer().nullable()();
  TextColumn get iconKey => text().withDefault(const Constant('savings'))();
}
