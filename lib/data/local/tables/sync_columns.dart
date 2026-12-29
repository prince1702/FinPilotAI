import 'package:drift/drift.dart';

/// Shared sync-readiness and soft-delete columns for every core table so
/// Firebase Auth and Firestore sync can be added later without breaking
/// local schema migrations.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text().nullable()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('pending'))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
