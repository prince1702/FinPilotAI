import 'package:finpilot_ai/data/local/app_database.dart';
import 'package:finpilot_ai/data/repositories/drift_category_repository.dart';
import 'package:finpilot_ai/data/repositories/drift_transaction_repository.dart';
import 'package:finpilot_ai/domain/entities/enums.dart';
import 'package:finpilot_ai/domain/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository categoryRepo;
  late DriftTransactionRepository txRepo;

  setUp(() {
    db = AppDatabase.inMemory();
    categoryRepo = DriftCategoryRepository(db);
    txRepo = DriftTransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default expense and income categories with no transactions',
      () async {
    final expenseCats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);
    final incomeCats =
        await categoryRepo.getCategories(type: TransactionEntryType.income);
    final txs = await txRepo.watchTransactions().first;

    expect(expenseCats, isNotEmpty);
    expect(incomeCats, isNotEmpty);
    expect(txs, isEmpty);
  });

  test('supports full Create, Read, Update, and soft Delete CRUD in paise',
      () async {
    final expenseCats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);
    final catId = expenseCats.first.id;
    final occurredAt = DateTime(2026, 12, 28, 10, 30);

    // Create
    final id = await txRepo.createTransaction(
      CreateTransactionInput(
        title: 'Fresh Mart',
        amountPaise: 12550,
        type: TransactionEntryType.expense,
        categoryId: catId,
        accountName: 'Cash',
        occurredAt: occurredAt,
        note: 'Weekly groceries',
      ),
    );

    // Read
    final created = await txRepo.getTransactionById(id);
    expect(created, isNotNull);
    expect(created!.title, 'Fresh Mart');
    expect(created.amountPaise, 12550);
    expect(created.syncStatus, SyncStatus.pending);
    expect(created.isDeleted, isFalse);

    // Update
    await txRepo.updateTransaction(
      UpdateTransactionInput(
        id: id,
        title: 'Fresh Mart Updated',
        amountPaise: 15075,
        type: TransactionEntryType.expense,
        categoryId: catId,
        accountName: 'Checking',
        occurredAt: occurredAt,
        status: TransactionStatus.pending,
        note: 'Updated receipt total',
      ),
    );

    final updated = await txRepo.getTransactionById(id);
    expect(updated, isNotNull);
    expect(updated!.title, 'Fresh Mart Updated');
    expect(updated.amountPaise, 15075);
    expect(updated.accountName, 'Checking');
    expect(updated.status, TransactionStatus.pending);
    expect(updated.syncStatus, SyncStatus.pending);

    // Soft delete
    await txRepo.deleteTransaction(id);
    final afterDeleteList = await txRepo.watchTransactions().first;
    final afterDeleteGet = await txRepo.getTransactionById(id);
    expect(afterDeleteList, isEmpty);
    expect(afterDeleteGet, isNull);

    // Row still exists in SQLite marked soft-deleted for future cloud sync
    final rawRows = await db.select(db.transactionsTable).get();
    expect(rawRows.length, 1);
    expect(rawRows.first.isDeleted, isTrue);
    expect(rawRows.first.syncStatus, 'deleted');
  });

  test('rejects non-positive amountPaise values', () async {
    final expenseCats =
        await categoryRepo.getCategories(type: TransactionEntryType.expense);
    final catId = expenseCats.first.id;

    expect(
      () => txRepo.createTransaction(
        CreateTransactionInput(
          title: 'Invalid',
          amountPaise: 0,
          type: TransactionEntryType.expense,
          categoryId: catId,
          accountName: 'Cash',
          occurredAt: DateTime.now(),
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });
}
