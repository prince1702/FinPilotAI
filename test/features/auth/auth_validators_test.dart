import 'package:finpilot_ai/features/auth/presentation/utils/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthValidators.validateFullName', () {
    test('rejects empty and single-character names', () {
      expect(AuthValidators.validateFullName(''), isNotNull);
      expect(AuthValidators.validateFullName('   '), isNotNull);
      expect(AuthValidators.validateFullName('A'), isNotNull);
    });

    test('accepts valid names', () {
      expect(AuthValidators.validateFullName('Priya Patel'), isNull);
    });
  });

  group('AuthValidators.validateEmail', () {
    test('rejects missing and malformed addresses', () {
      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('not-an-email'), isNotNull);
      expect(AuthValidators.validateEmail('a@b'), isNotNull);
      expect(AuthValidators.validateEmail('a @b.com'), isNotNull);
    });

    test('accepts valid email addresses', () {
      expect(AuthValidators.validateEmail('priya@example.com'), isNull);
      expect(AuthValidators.validateEmail('  priya+fp@example.co.in  '), isNull);
    });
  });

  group('AuthValidators.validatePassword', () {
    test('requires non-empty password for login', () {
      expect(AuthValidators.validatePassword(''), isNotNull);
      expect(AuthValidators.validatePassword('short'), isNull);
    });

    test('enforces length and complexity for registration', () {
      expect(
        AuthValidators.validatePassword('Short1', isRegistration: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('lowercaseonly', isRegistration: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('NoDigitsHere', isRegistration: true),
        isNotNull,
      );
      expect(
        AuthValidators.validatePassword('StrongPass1', isRegistration: true),
        isNull,
      );
    });
  });

  group('AuthValidators.validateConfirmPassword', () {
    test('rejects empty or mismatched confirmation', () {
      expect(AuthValidators.validateConfirmPassword('', 'Secret123'), isNotNull);
      expect(
        AuthValidators.validateConfirmPassword('Other123', 'Secret123'),
        isNotNull,
      );
    });

    test('accepts matching password', () {
      expect(
        AuthValidators.validateConfirmPassword('Secret123', 'Secret123'),
        isNull,
      );
    });
  });

  group('AuthValidators.validateConsent', () {
    test('requires explicit consent', () {
      expect(AuthValidators.validateConsent(false), isNotNull);
      expect(AuthValidators.validateConsent(null), isNotNull);
      expect(AuthValidators.validateConsent(true), isNull);
    });
  });

  group('AuthValidators.evaluatePasswordStrength', () {
    test('returns expected strength levels', () {
      expect(
        AuthValidators.evaluatePasswordStrength(''),
        PasswordStrengthLevel.empty,
      );
      expect(
        AuthValidators.evaluatePasswordStrength('abc12'),
        PasswordStrengthLevel.weak,
      );
      expect(
        AuthValidators.evaluatePasswordStrength('abcdefgh'),
        PasswordStrengthLevel.fair,
      );
      expect(
        AuthValidators.evaluatePasswordStrength('Abcdefg1'),
        PasswordStrengthLevel.good,
      );
      expect(
        AuthValidators.evaluatePasswordStrength('Example-1234'),
        PasswordStrengthLevel.strong,
      );
    });
  });
}
