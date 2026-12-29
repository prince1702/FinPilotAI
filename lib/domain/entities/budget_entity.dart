import 'enums.dart';

class BudgetEntity {
  const BudgetEntity({
    required this.id,
    required this.categoryId,
    required this.limitPaise,
    required this.monthKey,
    this.categoryName = '',
    this.categoryIconKey = 'category',
    this.ownerId,
    this.remoteId,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final String categoryIconKey;
  final int limitPaise;
  final String monthKey;
  final String? ownerId;
  final String? remoteId;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
}
