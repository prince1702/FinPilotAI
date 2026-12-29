import 'package:drift/drift.dart';

import '../../domain/entities/category_entity.dart';
import '../../domain/entities/enums.dart';
import '../../domain/repositories/category_repository.dart';
import '../local/app_database.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CategoryEntity>> watchCategories({TransactionEntryType? type}) {
    final query = _db.select(_db.categoriesTable)
      ..where((t) {
        final notDeleted = t.isDeleted.equals(false);
        if (type == null) return notDeleted;
        return notDeleted & t.type.equals(type.value);
      })
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name),
      ]);

    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<List<CategoryEntity>> getCategories({TransactionEntryType? type}) {
    return watchCategories(type: type).first;
  }

  CategoryEntity _mapRow(CategoriesTableData row) {
    return CategoryEntity(
      id: row.id,
      name: row.name,
      type: TransactionEntryType.fromValue(row.type),
      iconKey: row.iconKey,
      colorHex: row.colorHex,
      isDefault: row.isDefault,
      ownerId: row.ownerId,
      remoteId: row.remoteId,
      syncStatus: SyncStatus.fromValue(row.syncStatus),
      isDeleted: row.isDeleted,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true)
          .toLocal(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true)
          .toLocal(),
    );
  }
}
