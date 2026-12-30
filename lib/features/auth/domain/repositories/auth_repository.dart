import '../entities/auth_user.dart';

/// Domain contract for authentication operations.
///
/// Implementations must throw `AuthFailure` for handled authentication errors
/// and must never log or persist plaintext passwords or OAuth tokens.
abstract interface class AuthRepository {
  /// Emits the active user whenever authentication state changes.
  Stream<AuthUser?> authStateChanges();

  /// Returns the currently signed-in user, or `null` if signed out.
  AuthUser? get currentUser;

  /// Signs in with an email address and password.
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Creates an account with email and password, sets the display name, and
  /// sends an email verification link.
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  });

  /// Signs in using Google Sign-In and exchanges credentials with Firebase.
  ///
  /// Throws `AuthFailure(authCode: AuthFailureCode.googleSignInCancelled)` when
  /// the user cancels account selection.
  Future<AuthUser> signInWithGoogle();

  /// Sends a verification email to the currently signed-in user.
  Future<void> sendEmailVerification();

  /// Reloads the currently signed-in user's profile and returns the refreshed
  /// user state (including updated `emailVerified`).
  Future<AuthUser?> reloadCurrentUser();

  /// Requests a password reset email for [email].
  ///
  /// Implementations should avoid leaking whether [email] belongs to an
  /// existing account.
  Future<void> sendPasswordResetEmail(String email);

  /// Signs out from all active authentication sessions.
  Future<void> signOut();
}
