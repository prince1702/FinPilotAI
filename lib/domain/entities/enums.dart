/// Sync state for offline-first records prepared for future Firebase sync.
enum SyncStatus {
  pending('pending'),
  synced('synced'),
  deleted('deleted');

  const SyncStatus(this.value);
  final String value;

  static SyncStatus fromValue(String value) {
    return SyncStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

enum TransactionEntryType {
  expense('expense'),
  income('income');

  const TransactionEntryType(this.value);
  final String value;

  static TransactionEntryType fromValue(String value) {
    return value == 'income'
        ? TransactionEntryType.income
        : TransactionEntryType.expense;
  }
}

enum TransactionStatus {
  completed('completed'),
  pending('pending');

  const TransactionStatus(this.value);
  final String value;

  static TransactionStatus fromValue(String value) {
    return value == 'pending'
        ? TransactionStatus.pending
        : TransactionStatus.completed;
  }
}
