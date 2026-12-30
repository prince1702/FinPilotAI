import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../services/logger_service.dart';
import '../domain/entities/auth_failure.dart';
import '../domain/entities/auth_user.dart';
import '../domain/repositories/auth_repository.dart';

/// Firebase-backed implementation of [AuthRepository] supporting Email/Password
/// and Google Sign-In (v7 Credential Manager / GIS singleton API).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb.FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    LoggerService? logger,
    this.serverClientId = defaultWebServerClientId,
  })  : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
        _logger = logger ?? const LoggerService();

  /// Web OAuth 2.0 client ID (`client_type: 3`) configured in
  /// `android/app/google-services.json` for project `finpilot-ai-4a-7b632`.
  static const String defaultWebServerClientId =
      '910692009542-cn9dcd3sq6n2vgva65ug1igv48a57gs1.apps.googleusercontent.com';

  final fb.FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final LoggerService _logger;
  final String serverClientId;

  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize(serverClientId: serverClientId);
    _googleInitialized = true;
  }

  AuthUser? _mapUser(fb.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      emailVerified: user.emailVerified,
      providerIds: [
        for (final info in user.providerData)
          if (info.providerId.isNotEmpty) info.providerId,
      ],
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() =>
      _firebaseAuth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_firebaseAuth.currentUser);

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(credential.user);
      if (user == null) {
        throw const AuthFailure(
          'Unable to complete sign-in. Please try again.',
          authCode: AuthFailureCode.unknown,
        );
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Sign-in failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      _logger.error('Unexpected sign-in error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to sign in right now. Please try again.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const AuthFailure(
          'Unable to create your account. Please try again.',
          authCode: AuthFailureCode.unknown,
        );
      }

      final trimmedName = fullName.trim();
      if (trimmedName.isNotEmpty) {
        try {
          await fbUser.updateDisplayName(trimmedName);
        } on fb.FirebaseAuthException catch (e) {
          _logger.warning(
            'Display name update failed after registration (${e.code})',
            tag: 'Auth',
          );
        }
      }

      try {
        await fbUser.sendEmailVerification();
      } on fb.FirebaseAuthException catch (e) {
        _logger.warning(
          'Initial verification email failed (${e.code})',
          tag: 'Auth',
        );
      }

      await fbUser.reload();
      final refreshed = _mapUser(_firebaseAuth.currentUser ?? fbUser);
      if (refreshed == null) {
        throw const AuthFailure(
          'Account created, but session could not be loaded. Please sign in.',
          authCode: AuthFailureCode.unknown,
        );
      }
      return refreshed;
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Registration failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      _logger.error('Unexpected registration error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to create your account right now. Please try again.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    try {
      await _ensureGoogleInitialized();
      final account = await _googleSignIn.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final googleAuth = account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          'Google sign-in could not provide valid credentials.',
          authCode: AuthFailureCode.googleSignInFailed,
        );
      }

      // Exchange Google ID token with Firebase without logging credentials.
      final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
      final userCredential =
          await _firebaseAuth.signInWithCredential(credential);
      final user = _mapUser(userCredential.user);
      if (user == null) {
        throw const AuthFailure(
          'Unable to complete Google sign-in. Please try again.',
          authCode: AuthFailureCode.googleSignInFailed,
        );
      }
      return user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure(
          'Google sign-in was cancelled.',
          authCode: AuthFailureCode.googleSignInCancelled,
        );
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        _logger.warning(
          'Google Sign-In configuration error (${e.code.name})',
          tag: 'Auth',
        );
        throw const AuthFailure(
          'Google sign-in is not configured properly for this build.',
          authCode: AuthFailureCode.configurationError,
        );
      }
      _logger.warning('Google Sign-In failed (${e.code.name})', tag: 'Auth');
      throw const AuthFailure(
        'Google sign-in failed. Please try again.',
        authCode: AuthFailureCode.googleSignInFailed,
      );
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Firebase Google auth failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      _logger.error('Unexpected Google sign-in error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to sign in with Google right now. Please try again.',
        authCode: AuthFailureCode.googleSignInFailed,
      );
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        'No active account session found. Please sign in again.',
        authCode: AuthFailureCode.unauthenticated,
      );
    }
    try {
      await user.sendEmailVerification();
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Verification email failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } catch (_) {
      _logger.error('Unexpected verification email error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to send verification email right now. Please try again.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      return _mapUser(_firebaseAuth.currentUser);
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Reload user failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } catch (_) {
      _logger.error('Unexpected reload user error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to refresh verification status right now.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      // Prevent account enumeration for unknown email addresses.
      if (e.code == 'user-not-found') {
        _logger.info(
          'Password reset requested for unrecognized account',
          tag: 'Auth',
        );
        return;
      }
      _logger.warning('Password reset failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } catch (_) {
      _logger.error('Unexpected password reset error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to send reset instructions right now. Please try again.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (_googleInitialized) {
        try {
          await _googleSignIn.signOut();
        } catch (_) {
          _logger.warning('Google sign-out failed; continuing Firebase sign-out',
              tag: 'Auth');
        }
      }
      await _firebaseAuth.signOut();
    } on fb.FirebaseAuthException catch (e) {
      _logger.warning('Sign-out failed (${e.code})', tag: 'Auth');
      throw _mapFirebaseAuthException(e);
    } catch (_) {
      _logger.error('Unexpected sign-out error', tag: 'Auth');
      throw const AuthFailure(
        'Unable to sign out right now. Please try again.',
        authCode: AuthFailureCode.unknown,
      );
    }
  }

  AuthFailure _mapFirebaseAuthException(fb.FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'INVALID_LOGIN_CREDENTIALS' =>
        const AuthFailure(
          'Incorrect email or password. Please check your details and try again.',
          authCode: AuthFailureCode.invalidCredentials,
        ),
      'invalid-email' => const AuthFailure(
          'Enter a valid email address.',
          authCode: AuthFailureCode.invalidEmail,
        ),
      'email-already-in-use' => const AuthFailure(
          'An account with this email already exists. Try signing in instead.',
          authCode: AuthFailureCode.emailAlreadyInUse,
        ),
      'weak-password' => const AuthFailure(
          'Choose a stronger password with at least 8 characters.',
          authCode: AuthFailureCode.weakPassword,
        ),
      'user-disabled' => const AuthFailure(
          'This account has been disabled. Please contact support.',
          authCode: AuthFailureCode.userDisabled,
        ),
      'too-many-requests' => const AuthFailure(
          'Too many attempts. Please wait a moment and try again.',
          authCode: AuthFailureCode.tooManyRequests,
        ),
      'network-request-failed' => const AuthFailure(
          'No internet connection. Check your network and try again.',
          authCode: AuthFailureCode.networkError,
        ),
      'account-exists-with-different-credential' => const AuthFailure(
          'An account already exists with this email using a different sign-in method. Sign in with that method instead.',
          authCode: AuthFailureCode.accountExistsWithDifferentCredential,
        ),
      'requires-recent-login' => const AuthFailure(
          'Please sign in again to continue.',
          authCode: AuthFailureCode.requiresRecentLogin,
        ),
      'operation-not-allowed' => const AuthFailure(
          'This sign-in method is currently unavailable.',
          authCode: AuthFailureCode.operationNotAllowed,
        ),
      _ => const AuthFailure(
          'Authentication could not be completed. Please try again.',
          authCode: AuthFailureCode.unknown,
        ),
    };
  }
}
