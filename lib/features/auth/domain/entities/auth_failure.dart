import '../../../../core/errors/failure.dart';

/// Typed error categories for authentication operations.
enum AuthFailureCode {
  invalidCredentials,
  emailAlreadyInUse,
  weakPassword,
  invalidEmail,
  userDisabled,
  tooManyRequests,
  networkError,
  requiresRecentLogin,
  accountExistsWithDifferentCredential,
  googleSignInCancelled,
  googleSignInFailed,
  operationNotAllowed,
  unauthenticated,
  configurationError,
  unknown,
}

/// Safe, user-facing authentication failure that avoids exposing internal
/// details or leaking whether an email address is registered.
class AuthFailure extends Failure {
  const AuthFailure(
    super.message, {
    required this.authCode,
    super.code,
  });

  final AuthFailureCode authCode;

  /// Effective error code string, falling back to [authCode]'s enum name.
  String get effectiveCode => code ?? authCode.name;

  /// True when the user intentionally dismissed the sign-in flow.
  bool get isCancelled => authCode == AuthFailureCode.googleSignInCancelled;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthFailure &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          code == other.code &&
          authCode == other.authCode;

  @override
  int get hashCode => Object.hash(message, code, authCode);
}
