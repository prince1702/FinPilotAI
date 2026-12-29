import 'package:flutter/foundation.dart';

/// Minimal debug-only logger wrapper to avoid raw `print` calls.
class LoggerService {
  const LoggerService();

  void info(String message, {String tag = 'FinPilot'}) {
    if (kDebugMode) {
      debugPrint('[$tag][INFO] $message');
    }
  }

  void warning(String message, {String tag = 'FinPilot'}) {
    if (kDebugMode) {
      debugPrint('[$tag][WARN] $message');
    }
  }

  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String tag = 'FinPilot',
  }) {
    if (kDebugMode) {
      debugPrint('[$tag][ERROR] $message');
      if (error != null) debugPrint('  error: $error');
      if (stackTrace != null) debugPrint('  stackTrace: $stackTrace');
    }
  }
}
