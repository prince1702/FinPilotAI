/// Password strength level used by registration feedback.
enum PasswordStrengthLevel {
  empty('Password strength', 0),
  weak('Weak', 1),
  fair('Fair', 2),
  good('Good', 3),
  strong('Strong', 4);

  const PasswordStrengthLevel(this.label, this.bars);

  final String label;
  final int bars;
}

/// Reusable, pure validation utilities for authentication forms.
abstract final class AuthValidators {
  static const int minPasswordLength = 8;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _lowercasePattern = RegExp('[a-z]');
  static final RegExp _uppercasePattern = RegExp('[A-Z]');
  static final RegExp _digitPattern = RegExp('[0-9]');
  static final RegExp _symbolPattern = RegExp(r'[^a-zA-Z0-9\s]');

  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter your full name.';
    }
    if (trimmed.length < 2) {
      return 'Enter at least 2 characters.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter your email address.';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    bool isRegistration = false,
  }) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Enter your password.';
    }
    if (isRegistration) {
      if (raw.length < minPasswordLength) {
        return 'Use at least $minPasswordLength characters.';
      }
      if (!_lowercasePattern.hasMatch(raw) ||
          !_uppercasePattern.hasMatch(raw) ||
          !_digitPattern.hasMatch(raw)) {
        return 'Include upper and lower case letters and a number.';
      }
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Confirm your password.';
    }
    if (raw != password) {
      return 'Passwords don’t match.';
    }
    return null;
  }

  static String? validateConsent(bool? accepted) {
    if (accepted != true) {
      return 'Accept the Terms and Privacy Policy to continue.';
    }
    return null;
  }

  static PasswordStrengthLevel evaluatePasswordStrength(String value) {
    if (value.isEmpty) return PasswordStrengthLevel.empty;
    if (value.length < minPasswordLength) return PasswordStrengthLevel.weak;

    final variety = [
      _lowercasePattern,
      _uppercasePattern,
      _digitPattern,
      _symbolPattern,
    ].where((pattern) => pattern.hasMatch(value)).length;

    if (value.length >= 12 && variety >= 3) {
      return PasswordStrengthLevel.strong;
    }
    if (variety >= 3 || value.length >= 14) {
      return PasswordStrengthLevel.good;
    }
    return PasswordStrengthLevel.fair;
  }
}
