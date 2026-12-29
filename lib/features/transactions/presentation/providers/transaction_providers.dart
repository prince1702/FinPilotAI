import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/providers/database_providers.dart';
import '../../../../domain/entities/category_entity.dart';
import '../../../../domain/entities/enums.dart';
import '../../../../domain/entities/transaction_entity.dart';
import '../../../../domain/repositories/transaction_repository.dart';

/// Reactive stream of categories filtered by optional [type].
final categoriesProvider = StreamProvider.autoDispose
    .family<List<CategoryEntity>, TransactionEntryType?>((ref, type) {
  return ref.watch(categoryRepositoryProvider).watchCategories(type: type);
});

/// Reactive stream of all non-deleted transactions sorted newest first.
final transactionsStreamProvider =
    StreamProvider.autoDispose<List<TransactionEntity>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchTransactions();
});

/// Fetches a single transaction by ID for edit mode.
final transactionByIdProvider = FutureProvider.autoDispose
    .family<TransactionEntity?, String>((ref, id) {
  return ref.watch(transactionRepositoryProvider).getTransactionById(id);
});

/// Derived inflow/outflow/net summary across all visible transactions in
/// integer paise.
class TransactionSummary {
  const TransactionSummary({
    required this.inflowPaise,
    required this.outflowPaise,
  });

  final int inflowPaise;
  final int outflowPaise;

  int get netPaise => inflowPaise - outflowPaise;
}

final transactionSummaryProvider = Provider.autoDispose<TransactionSummary>(
  (ref) {
    final asyncList = ref.watch(transactionsStreamProvider);
    final transactions = asyncList.value ?? const <TransactionEntity>[];

    var inflow = 0;
    var outflow = 0;
    for (final tx in transactions) {
      if (tx.isIncome) {
        inflow += tx.amountPaise;
      } else {
        outflow += tx.amountPaise;
      }
    }

    return TransactionSummary(inflowPaise: inflow, outflowPaise: outflow);
  },
);

/// Riverpod 3 AsyncNotifier handling transaction Create, Update, and Delete.
class TransactionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String> create(CreateTransactionInput input) async {
    state = const AsyncLoading();
    try {
      final id =
          await ref.read(transactionRepositoryProvider).createTransaction(input);
      state = const AsyncData(null);
      return id;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> updateEntry(UpdateTransactionInput input) async {
    state = const AsyncLoading();
    try {
      await ref.read(transactionRepositoryProvider).updateTransaction(input);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(transactionRepositoryProvider).deleteTransaction(id);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

final transactionControllerProvider =
    AsyncNotifierProvider<TransactionController, void>(
  TransactionController.new,
);
