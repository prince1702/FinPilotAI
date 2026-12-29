import 'enums.dart';

class SavingsGoalEntity {
  const SavingsGoalEntity({
    required this.id,
    required this.title,
    required this.targetPaise,
    required this.savedPaise,
    this.targetDate,
    this.iconKey = 'savings',
    this.ownerId,
    this.remoteId,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final int targetPaise;
  final int savedPaise;
  final DateTime? targetDate;
  final String iconKey;
  final String? ownerId;
  final String? remoteId;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
}
