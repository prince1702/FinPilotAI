/// Integer-paise currency formatting and parsing helpers for INR (₹).
///
/// All monetary values in FinPilot AI are stored as integer paise (`100` paise
/// = `₹1.00`) to avoid floating-point rounding errors.
abstract final class MoneyFormatter {
  static const String symbol = '₹';

  /// Formats integer [paise] into Indian numbering style (e.g. `₹1,23,456.78`).
  static String formatPaise(
    int paise, {
    bool showDecimals = true,
    bool showPlusSign = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remainder = absPaise % 100;

    final groupedRupees = _formatIndianGrouping(rupees);
    final sign = isNegative
        ? '-'
        : (showPlusSign && paise > 0 ? '+' : '');

    if (!showDecimals) {
      return '$sign$symbol$groupedRupees';
    }
    final paisePart = remainder.toString().padLeft(2, '0');
    return '$sign$symbol$groupedRupees.$paisePart';
  }

  /// Parses a user-entered INR string strictly into integer paise.
  ///
  /// Returns `null` if the input is empty, negative, non-numeric, or has more
  /// than two decimal places. Never uses floating-point arithmetic.
  static int? parseToPaise(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return null;

    cleaned = cleaned
        .replaceAll(symbol, '')
        .replaceAll(',', '')
        .replaceAll(' ', '');

    if (cleaned.isEmpty || cleaned.startsWith('-')) return null;

    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;

    final decimalRaw = match.group(2) ?? '';
    final paisePart = decimalRaw.padRight(2, '0');
    final paise = int.tryParse(paisePart);
    if (paise == null) return null;

    return (rupees * 100) + paise;
  }

  static String _formatIndianGrouping(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];

    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '${groups.join(',')},$lastThree';
  }
}
