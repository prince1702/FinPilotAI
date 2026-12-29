import 'enums.dart';

class CategoryEntity {
  const CategoryEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    this.colorHex,
    this.isDefault = false,
    this.ownerId,
    this.remoteId,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final TransactionEntryType type;
  final String iconKey;
  final int? colorHex;
  final bool isDefault;
  final String? ownerId;
  final String? remoteId;
  final SyncStatus syncStatus;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
}
