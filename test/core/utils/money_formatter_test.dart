import 'package:finpilot_ai/core/utils/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter.formatPaise', () {
    test('formats zero and small paise values', () {
      expect(MoneyFormatter.formatPaise(0), '₹0.00');
      expect(MoneyFormatter.formatPaise(50), '₹0.50');
      expect(MoneyFormatter.formatPaise(5), '₹0.05');
      expect(MoneyFormatter.formatPaise(0, showDecimals: false), '₹0');
    });

    test('formats Indian numbering groups cleanly', () {
      expect(MoneyFormatter.formatPaise(100000), '₹1,000.00');
      expect(MoneyFormatter.formatPaise(12345678), '₹1,23,456.78');
      expect(MoneyFormatter.formatPaise(100000000), '₹10,00,000.00');
    });

    test('handles negative and signed positive values', () {
      expect(MoneyFormatter.formatPaise(-8460), '-₹84.60');
      expect(MoneyFormatter.formatPaise(50000, showPlusSign: true), '+₹500.00');
      expect(MoneyFormatter.formatPaise(-50000, showPlusSign: true), '-₹500.00');
    });
  });

  group('MoneyFormatter.parseToPaise', () {
    test('parses valid INR strings into exact integer paise', () {
      expect(MoneyFormatter.parseToPaise('100'), 10000);
      expect(MoneyFormatter.parseToPaise('100.5'), 10050);
      expect(MoneyFormatter.parseToPaise('100.50'), 10050);
      expect(MoneyFormatter.parseToPaise('₹1,23,456.78'), 12345678);
      expect(MoneyFormatter.parseToPaise(' 19.99 '), 1999);
    });

    test('rejects invalid, negative, empty, and over-precise inputs', () {
      expect(MoneyFormatter.parseToPaise(''), isNull);
      expect(MoneyFormatter.parseToPaise('   '), isNull);
      expect(MoneyFormatter.parseToPaise('-10.00'), isNull);
      expect(MoneyFormatter.parseToPaise('abc'), isNull);
      expect(MoneyFormatter.parseToPaise('12.345'), isNull);
    });
  });
}
