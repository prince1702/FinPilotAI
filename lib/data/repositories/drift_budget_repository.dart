import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/budget_entity.dart';
import '../../domain/entities/enums.dart';
import '../../domain/repositories/budget_repository.dart';
import '../local/app_database.dart';

class DriftBudgetRepository implements BudgetRepository {
  DriftBudgetRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<BudgetEntity>> watchBudgetsForMonth(String monthKey) {
    final query = _db.select(_db.budgetsTable).join([
      leftOuterJoin(
        _db.categoriesTable,
        _db.categoriesTable.id.equalsExp(_db.budgetsTable.categoryId),
      ),
    ])
      ..where(
        _db.budgetsTable.isDeleted.equals(false) &
            _db.budgetsTable.monthKey.equals(monthKey),
      )
      ..orderBy([OrderingTerm.asc(_db.categoriesTable.name)]);

    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<String> upsertBudget(UpsertBudgetInput input) async {
    if (input.limitPaise <= 0) {
      throw ArgumentError.value(
        input.limitPaise,
        'limitPaise',
        'Budget limit must be greater than 0 paise.',
      );
    }

    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(input.monthKey)) {
      throw ArgumentError.value(
        input.monthKey,
        'monthKey',
        'Month key must use YYYY-MM format.',
      );
    }

    return _db.transaction(() async {
      final category =
          await (_db.select(_db.categoriesTable)..where(
                (t) =>
                    t.id.equals(input.categoryId) & t.isDeleted.equals(false),
              ))
              .getSingleOrNull();

      if (category == null) {
        throw StateError('Selected category does not exist.');
      }
      if (category.type != TransactionEntryType.expense.value) {
        throw ArgumentError.value(
          input.categoryId,
          'categoryId',
          'Budgets can only be created for expense categories.',
        );
      }

      // Only local budgets are managed here until an authenticated owner is set.
      // Reuse an active row first, or the most recently deleted row if recreating.
      final existing =
          await (_db.select(_db.budgetsTable)
                ..where(
                  (t) =>
                      t.categoryId.equals(input.categoryId) &
                      t.monthKey.equals(input.monthKey) &
                      t.ownerId.isNull(),
                )
                ..orderBy([
                  (t) => OrderingTerm.asc(t.isDeleted),
                  (t) => OrderingTerm.desc(t.updatedAt),
                  (t) => OrderingTerm.asc(t.id),
                ])
                ..limit(1))
              .getSingleOrNull();

      final now = DateTime.now().toUtc().millisecondsSinceEpoch;

      if (existing != null) {
        await (_db.update(
          _db.budgetsTable,
        )..where((t) => t.id.equals(existing.id))).write(
          BudgetsTableCompanion(
            limitPaise: Value(input.limitPaise),
            isDeleted: const Value(false),
            syncStatus: const Value('pending'),
            updatedAt: Value(now),
          ),
        );
        return existing.id;
      }

      final id = _uuid.v4();
      await _db
          .into(_db.budgetsTable)
          .insert(
            BudgetsTableCompanion.insert(
              id: id,
              categoryId: input.categoryId,
              limitPaise: input.limitPaise,
              monthKey: input.monthKey,
              syncStatus: const Value('pending'),
              isDeleted: const Value(false),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return id;
    });
  }

  @override
  Future<void> deleteBudget(String id) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.budgetsTable)..where((t) => t.id.equals(id))).write(
      BudgetsTableCompanion(
        isDeleted: const Value(true),
        syncStatus: const Value('deleted'),
        updatedAt: Value(now),
      ),
    );
  }

  BudgetEntity _mapRow(TypedResult row) {
    final budget = row.readTable(_db.budgetsTable);
    final category = row.readTableOrNull(_db.categoriesTable);

    return BudgetEntity(
      id: budget.id,
      categoryId: budget.categoryId,
      categoryName: category?.name ?? 'Other',
      categoryIconKey: category?.iconKey ?? 'category',
      limitPaise: budget.limitPaise,
      monthKey: budget.monthKey,
      ownerId: budget.ownerId,
      remoteId: budget.remoteId,
      syncStatus: SyncStatus.fromValue(budget.syncStatus),
      isDeleted: budget.isDeleted,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(budget.createdAt, isUtc: true)
              .toLocal(),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(budget.updatedAt, isUtc: true)
              .toLocal(),
    );
  }
}
