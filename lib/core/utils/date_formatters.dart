/// Lightweight date formatting and grouping helpers with no extra packages.
abstract final class DateFormatters {
  static const _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Returns `YYYY-MM` key for monthly budgeting and aggregation.
  static String monthKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  /// Returns short month name such as `Dec`.
  static String shortMonth(int month) => _monthsShort[(month - 1).clamp(0, 11)];

  /// Formats a date as `28 Dec 2026`.
  static String fullDate(DateTime date) =>
      '${date.day} ${shortMonth(date.month)} ${date.year}';

  /// Formats a date as `28 Dec`.
  static String shortDate(DateTime date) =>
      '${date.day} ${shortMonth(date.month)}';

  /// Groups dates into `Today`, `Yesterday`, or formatted date headers.
  static String dayGroupLabel(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Today · ${shortDate(date)}';
    if (diffDays == 1) return 'Yesterday · ${shortDate(date)}';
    return fullDate(date);
  }
}
