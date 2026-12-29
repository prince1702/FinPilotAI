import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/enums.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../local/app_database.dart';

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    final query = _db.select(_db.transactionsTable).join([
      leftOuterJoin(
        _db.categoriesTable,
        _db.categoriesTable.id.equalsExp(_db.transactionsTable.categoryId),
      ),
    ])
      ..where(_db.transactionsTable.isDeleted.equals(false))
      ..orderBy([
        OrderingTerm.desc(_db.transactionsTable.occurredAt),
        OrderingTerm.desc(_db.transactionsTable.createdAt),
      ]);

    return query.watch().map((rows) => rows.map(_mapJoinedRow).toList());
  }

  @override
  Future<TransactionEntity?> getTransactionById(String id) async {
    final query = _db.select(_db.transactionsTable).join([
      leftOuterJoin(
        _db.categoriesTable,
        _db.categoriesTable.id.equalsExp(_db.transactionsTable.categoryId),
      ),
    ])
      ..where(
        _db.transactionsTable.id.equals(id) &
            _db.transactionsTable.isDeleted.equals(false),
      );

    final row = await query.getSingleOrNull();
    return row == null ? null : _mapJoinedRow(row);
  }

  @override
  Future<String> createTransaction(CreateTransactionInput input) async {
    if (input.amountPaise <= 0) {
      throw ArgumentError.value(
        input.amountPaise,
        'amountPaise',
        'Transaction amount must be greater than 0 paise.',
      );
    }

    final id = _uuid.v4();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final trimmedNote = input.note?.trim();

    await _db.into(_db.transactionsTable).insert(
          TransactionsTableCompanion.insert(
            id: id,
            title: input.title.trim(),
            amountPaise: input.amountPaise,
            type: input.type.value,
            categoryId: input.categoryId,
            accountName: input.accountName.trim(),
            status: Value(input.status.value),
            note: Value(
              trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
            ),
            occurredAt: input.occurredAt.toUtc().millisecondsSinceEpoch,
            syncStatus: const Value('pending'),
            isDeleted: const Value(false),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  @override
  Future<void> updateTransaction(UpdateTransactionInput input) async {
    if (input.amountPaise <= 0) {
      throw ArgumentError.value(
        input.amountPaise,
        'amountPaise',
        'Transaction amount must be greater than 0 paise.',
      );
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final trimmedNote = input.note?.trim();

    await (_db.update(_db.transactionsTable)
          ..where((t) => t.id.equals(input.id)))
        .write(
      TransactionsTableCompanion(
        title: Value(input.title.trim()),
        amountPaise: Value(input.amountPaise),
        type: Value(input.type.value),
        categoryId: Value(input.categoryId),
        accountName: Value(input.accountName.trim()),
        status: Value(input.status.value),
        note: Value(
          trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        ),
        occurredAt: Value(input.occurredAt.toUtc().millisecondsSinceEpoch),
        syncStatus: const Value('pending'),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await (_db.update(_db.transactionsTable)..where((t) => t.id.equals(id)))
        .write(
      TransactionsTableCompanion(
        isDeleted: const Value(true),
        syncStatus: const Value('deleted'),
        updatedAt: Value(now),
      ),
    );
  }

  TransactionEntity _mapJoinedRow(TypedResult row) {
    final tx = row.readTable(_db.transactionsTable);
    final category = row.readTableOrNull(_db.categoriesTable);

    return TransactionEntity(
      id: tx.id,
      title: tx.title,
      amountPaise: tx.amountPaise,
      type: TransactionEntryType.fromValue(tx.type),
      categoryId: tx.categoryId,
      categoryName: category?.name ?? 'Other',
      categoryIconKey: category?.iconKey ?? 'category',
      accountName: tx.accountName,
      status: TransactionStatus.fromValue(tx.status),
      note: tx.note,
      occurredAt: DateTime.fromMillisecondsSinceEpoch(tx.occurredAt, isUtc: true)
          .toLocal(),
      ownerId: tx.ownerId,
      remoteId: tx.remoteId,
      syncStatus: SyncStatus.fromValue(tx.syncStatus),
      isDeleted: tx.isDeleted,
      createdAt: DateTime.fromMillisecondsSinceEpoch(tx.createdAt, isUtc: true)
          .toLocal(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(tx.updatedAt, isUtc: true)
          .toLocal(),
    );
  }
}
