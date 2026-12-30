import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:finpilot_ai/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

class _VersionOneDatabase extends AppDatabase {
  _VersionOneDatabase(File file) : super(NativeDatabase(file));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await super.migration.onCreate(m);
      // Version 1 had these same tables without the partial indexes.
      await customStatement('DROP INDEX budgets_active_local');
      await customStatement('DROP INDEX budgets_active_owned');
    },
  );
}

Future<void> _insertBudget(
  AppDatabase db,
  String id, {
  String? owner,
  bool deleted = false,
}) async {
  await db
      .into(db.budgetsTable)
      .insert(
        BudgetsTableCompanion.insert(
          id: id,
          ownerId: Value(owner),
          categoryId: 'cat_exp_groceries',
          limitPaise: 12345,
          monthKey: '2026-12',
          isDeleted: Value(deleted),
          createdAt: 1,
          updatedAt: 2,
        ),
      );
}

void main() {
  late File file;

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp(
      'finpilot_migration_',
    );
    addTearDown(() => directory.delete(recursive: true));
    file = File('${directory.path}/finpilot.sqlite');
  });

  test(
    'v1 upgrade preserves rows and enforces active uniqueness per owner',
    () async {
      final v1 = _VersionOneDatabase(file);
      try {
        await _insertBudget(v1, 'local');
        await _insertBudget(v1, 'old', deleted: true);
        await _insertBudget(v1, 'alice', owner: 'alice');
        await _insertBudget(v1, 'bob', owner: 'bob');
      } finally {
        await v1.close();
      }

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final rows = await db.select(db.budgetsTable).get();
      expect(
        rows.map((r) => r.id),
        unorderedEquals(['local', 'old', 'alice', 'bob']),
      );
      expect(
        rows.every((row) => row.limitPaise == 12345 && row.updatedAt == 2),
        isTrue,
      );
      expect(rows.singleWhere((row) => row.id == 'old').isDeleted, isTrue);
      final uniqueFailure = throwsA(
        predicate<Object>(
          (err) => err.toString().contains('UNIQUE constraint failed'),
        ),
      );
      await expectLater(_insertBudget(db, 'local-duplicate'), uniqueFailure);
      await expectLater(
        _insertBudget(db, 'alice-duplicate', owner: 'alice'),
        uniqueFailure,
      );
      await _insertBudget(db, 'charlie', owner: 'charlie');
      await _insertBudget(db, 'another-tombstone', deleted: true);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test(
    'v1 upgrade with duplicate actives blocks and preserves both rows',
    () async {
      final v1 = _VersionOneDatabase(file);
      try {
        await _insertBudget(v1, 'first');
        await _insertBudget(v1, 'second');
      } finally {
        await v1.close();
      }

      final db = AppDatabase(NativeDatabase(file));
      try {
        await expectLater(
          db.select(db.budgetsTable).get(),
          throwsA(
            predicate<Object>(
              (err) => err.toString().contains('duplicate active'),
            ),
          ),
        );
      } finally {
        await db.close();
      }
      final unchanged = _VersionOneDatabase(file);
      addTearDown(unchanged.close);
      expect(
        (await unchanged.select(unchanged.budgetsTable).get()).map((r) => r.id),
        unorderedEquals(['first', 'second']),
      );
      expect(
        (await unchanged.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        1,
      );
    },
  );
}
