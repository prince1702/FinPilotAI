/// Base exception type for data and service layer errors.
class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() =>
      code == null ? 'AppException: $message' : 'AppException($code): $message';
}

/// Thrown when a local storage or database operation fails.
class CacheException extends AppException {
  const CacheException(super.message, {super.code, super.cause});
}

/// Thrown when a remote network or API operation fails.
class NetworkException extends AppException {
  const NetworkException(super.message, {super.code, super.cause});
}

/// Thrown when input or domain validation fails.
class ValidationException extends AppException {
  const ValidationException(super.message, {super.code, super.cause});
}
