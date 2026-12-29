import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/savings_goal_entity.dart';
import '../../domain/repositories/goal_repository.dart';
import '../local/app_database.dart';

class DriftGoalRepository implements GoalRepository {
  DriftGoalRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<SavingsGoalEntity>> watchGoals() {
    final query = _db.select(_db.savingsGoalsTable)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);

    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<String> createGoal(CreateGoalInput input) async {
    if (input.targetPaise <= 0) {
      throw ArgumentError.value(
        input.targetPaise,
        'targetPaise',
        'Goal target must be greater than 0 paise.',
      );
    }
    if (input.savedPaise < 0) {
      throw ArgumentError.value(
        input.savedPaise,
        'savedPaise',
        'Saved amount cannot be negative.',
      );
    }

    final id = _uuid.v4();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await _db.into(_db.savingsGoalsTable).insert(
          SavingsGoalsTableCompanion.insert(
            id: id,
            title: input.title.trim(),
            targetPaise: input.targetPaise,
            savedPaise: Value(input.savedPaise),
            targetDate: Value(input.targetDate?.toUtc().millisecondsSinceEpoch),
            iconKey: Value(input.iconKey),
            syncStatus: const Value('pending'),
            isDeleted: const Value(false),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  @override
  Future<void> updateGoal(UpdateGoalInput input) async {
    if (input.targetPaise <= 0) {
      throw ArgumentError.value(
        input.targetPaise,
        'targetPaise',
        'Goal target must be greater than 0 paise.',
      );
    }
    if (input.savedPaise < 0) {
      throw ArgumentError.value(
        input.savedPaise,
        'savedPaise',
        'Saved amount cannot be negative.',
      );
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.savingsGoalsTable)
          ..where((t) => t.id.equals(input.id)))
        .write(
      SavingsGoalsTableCompanion(
        title: Value(input.title.trim()),
        targetPaise: Value(input.targetPaise),
        savedPaise: Value(input.savedPaise),
        targetDate: Value(input.targetDate?.toUtc().millisecondsSinceEpoch),
        iconKey: Value(input.iconKey),
        syncStatus: const Value('pending'),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> addContribution(String id, int amountPaise) async {
    if (amountPaise <= 0) {
      throw ArgumentError.value(
        amountPaise,
        'amountPaise',
        'Contribution must be greater than 0 paise.',
      );
    }

    await _db.transaction(() async {
      final row = await (_db.select(_db.savingsGoalsTable)
            ..where((t) => t.id.equals(id) & t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (row == null) return;

      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      await (_db.update(_db.savingsGoalsTable)..where((t) => t.id.equals(id)))
          .write(
        SavingsGoalsTableCompanion(
          savedPaise: Value(row.savedPaise + amountPaise),
          syncStatus: const Value('pending'),
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> deleteGoal(String id) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.savingsGoalsTable)..where((t) => t.id.equals(id)))
        .write(
      SavingsGoalsTableCompanion(
        isDeleted: const Value(true),
        syncStatus: const Value('deleted'),
        updatedAt: Value(now),
      ),
    );
  }

  SavingsGoalEntity _mapRow(SavingsGoalsTableData row) {
    return SavingsGoalEntity(
      id: row.id,
      title: row.title,
      targetPaise: row.targetPaise,
      savedPaise: row.savedPaise,
      targetDate: row.targetDate == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.targetDate!, isUtc: true)
              .toLocal(),
      iconKey: row.iconKey,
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
