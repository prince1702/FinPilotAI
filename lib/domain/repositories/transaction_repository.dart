import '../entities/enums.dart';
import '../entities/transaction_entity.dart';

class CreateTransactionInput {
  const CreateTransactionInput({
    required this.title,
    required this.amountPaise,
    required this.type,
    required this.categoryId,
    required this.accountName,
    required this.occurredAt,
    this.status = TransactionStatus.completed,
    this.note,
  });

  final String title;
  final int amountPaise;
  final TransactionEntryType type;
  final String categoryId;
  final String accountName;
  final DateTime occurredAt;
  final TransactionStatus status;
  final String? note;
}

class UpdateTransactionInput {
  const UpdateTransactionInput({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.type,
    required this.categoryId,
    required this.accountName,
    required this.occurredAt,
    required this.status,
    this.note,
  });

  final String id;
  final String title;
  final int amountPaise;
  final TransactionEntryType type;
  final String categoryId;
  final String accountName;
  final DateTime occurredAt;
  final TransactionStatus status;
  final String? note;
}

abstract interface class TransactionRepository {
  Stream<List<TransactionEntity>> watchTransactions();
  Future<TransactionEntity?> getTransactionById(String id);
  Future<String> createTransaction(CreateTransactionInput input);
  Future<void> updateTransaction(UpdateTransactionInput input);
  Future<void> deleteTransaction(String id);
}
