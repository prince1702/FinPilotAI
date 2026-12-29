import 'enums.dart';

class TransactionEntity {
  const TransactionEntity({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.type,
    required this.categoryId,
    required this.accountName,
    this.categoryName = '',
    this.categoryIconKey = 'category',
    this.status = TransactionStatus.completed,
    this.note,
    required this.occurredAt,
    this.ownerId,
    this.remoteId,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int amountPaise;
  final TransactionEntryType type;
  final String categoryId;
  final String categoryName;
  final String categoryIconKey;
  final String accountName;
  final TransactionStatus status;
  final String? note;
  final DateTime occurredAt;
  final String? ownerId;
  final String? remoteId;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isIncome => type == TransactionEntryType.income;
}
