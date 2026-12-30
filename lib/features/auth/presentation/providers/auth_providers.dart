import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firebase_auth_repository.dart';
import '../../domain/entities/auth_failure.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Repository provider overridden with mocks in tests.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

/// Live Firebase authentication state stream.
final authStateStreamProvider = StreamProvider<AuthUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

/// Latest authenticated user snapshot from the auth stream, falling back to
/// the repository's synchronous `currentUser`.
final currentAuthUserProvider = Provider<AuthUser?>((ref) {
  final streamValue = ref.watch(authStateStreamProvider);
  return streamValue.maybeWhen(
    data: (user) => user,
    orElse: () => ref.read(authRepositoryProvider).currentUser,
  );
});

/// Active authentication operation used to drive button-level loading states
/// and prevent duplicate submissions.
enum AuthActionType {
  none,
  login,
  register,
  googleSignIn,
  sendPasswordReset,
  resendVerification,
  checkVerification,
  resendPasswordReset,
  signOut,
}

/// Immutable state for authentication actions and UI feedback.
class AuthState {
  const AuthState({
    this.activeAction = AuthActionType.none,
    this.errorMessage,
    this.infoMessage,
    this.resendCooldownSeconds = 0,
  });

  final AuthActionType activeAction;
  final String? errorMessage;
  final String? infoMessage;
  final int resendCooldownSeconds;

  bool get isBusy => activeAction != AuthActionType.none;
  bool get canResend => resendCooldownSeconds == 0 && !isBusy;

  AuthState copyWith({
    AuthActionType? activeAction,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    int? resendCooldownSeconds,
  }) {
    return AuthState(
      activeAction: activeAction ?? this.activeAction,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      resendCooldownSeconds:
          resendCooldownSeconds ?? this.resendCooldownSeconds,
    );
  }
}

/// Riverpod 3 controller coordinating authentication workflows outside widgets.
class AuthController extends Notifier<AuthState> {
  static const int defaultResendCooldownSeconds = 60;

  Timer? _cooldownTimer;

  @override
  AuthState build() {
    ref.onDispose(() {
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
    });
    return const AuthState();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  void clearMessages() {
    if (state.errorMessage == null && state.infoMessage == null) return;
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  Future<AuthUser?> signIn({
    required String email,
    required String password,
  }) async {
    if (state.isBusy) return null;
    state = state.copyWith(
      activeAction: AuthActionType.login,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _repository.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (!ref.mounted) return user;
      state = state.copyWith(activeAction: AuthActionType.none);
      return user;
    } on AuthFailure catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return null;
    }
  }

  Future<AuthUser?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (state.isBusy) return null;
    state = state.copyWith(
      activeAction: AuthActionType.register,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _repository.registerWithEmailAndPassword(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      if (!ref.mounted) return user;
      startResendCooldown();
      state = state.copyWith(
        activeAction: AuthActionType.none,
        infoMessage: 'Verification email sent. Check your inbox.',
      );
      return user;
    } on AuthFailure catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to create your account right now. Please try again.',
      );
      return null;
    }
  }

  Future<AuthUser?> signInWithGoogle() async {
    if (state.isBusy) return null;
    state = state.copyWith(
      activeAction: AuthActionType.googleSignIn,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _repository.signInWithGoogle();
      state = state.copyWith(activeAction: AuthActionType.none);
      return user;
    } on AuthFailure catch (e) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.isCancelled ? null : e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to complete Google sign-in right now.',
      );
      return null;
    }
  }

  Future<bool> sendPasswordReset(
    String email, {
    bool isResend = false,
  }) async {
    if (state.isBusy) return false;
    if (isResend && state.resendCooldownSeconds > 0) return false;

    state = state.copyWith(
      activeAction: isResend
          ? AuthActionType.resendPasswordReset
          : AuthActionType.sendPasswordReset,
      clearError: true,
      clearInfo: true,
    );
    try {
      await _repository.sendPasswordResetEmail(email.trim());
      startResendCooldown();
      state = state.copyWith(
        activeAction: AuthActionType.none,
        infoMessage:
            'If an account exists for that email, a reset link has been sent.',
      );
      return true;
    } on AuthFailure catch (e) {
      // Avoid account enumeration: treat not-found safely as success when
      // requested via password reset.
      if (e.authCode == AuthFailureCode.invalidCredentials) {
        startResendCooldown();
        state = state.copyWith(
          activeAction: AuthActionType.none,
          infoMessage:
              'If an account exists for that email, a reset link has been sent.',
        );
        return true;
      }
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to send reset instructions right now.',
      );
      return false;
    }
  }

  Future<bool> resendVerificationEmail() async {
    if (state.isBusy || state.resendCooldownSeconds > 0) return false;
    state = state.copyWith(
      activeAction: AuthActionType.resendVerification,
      clearError: true,
      clearInfo: true,
    );
    try {
      await _repository.sendEmailVerification();
      startResendCooldown();
      state = state.copyWith(
        activeAction: AuthActionType.none,
        infoMessage: 'A new verification link has been sent to your email.',
      );
      return true;
    } on AuthFailure catch (e) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to resend the verification email right now.',
      );
      return false;
    }
  }

  /// Refreshes the user's verification status from Firebase.
  /// Returns the refreshed user if verified, otherwise `null`.
  Future<AuthUser?> checkEmailVerified() async {
    if (state.isBusy) return null;
    state = state.copyWith(
      activeAction: AuthActionType.checkVerification,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _repository.reloadCurrentUser();
      if (user == null) {
        state = state.copyWith(
          activeAction: AuthActionType.none,
          errorMessage: 'Your session ended. Please sign in again.',
        );
        return null;
      }
      if (!user.emailVerified) {
        state = state.copyWith(
          activeAction: AuthActionType.none,
          errorMessage:
              'Your email is not verified yet. Open the link in your inbox and try again.',
        );
        return null;
      }
      state = state.copyWith(
        activeAction: AuthActionType.none,
        infoMessage: 'Email verified successfully.',
      );
      return user;
    } on AuthFailure catch (e) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to check verification status right now.',
      );
      return null;
    }
  }

  Future<bool> signOut() async {
    if (state.isBusy) return false;
    state = state.copyWith(
      activeAction: AuthActionType.signOut,
      clearError: true,
      clearInfo: true,
    );
    try {
      await _repository.signOut();
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
      state = const AuthState();
      return true;
    } on AuthFailure catch (e) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        activeAction: AuthActionType.none,
        errorMessage: 'Unable to sign out right now. Please try again.',
      );
      return false;
    }
  }

  void startResendCooldown([int seconds = defaultResendCooldownSeconds]) {
    _cooldownTimer?.cancel();
    if (!ref.mounted) return;
    state = state.copyWith(resendCooldownSeconds: seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted) {
        timer.cancel();
        _cooldownTimer = null;
        return;
      }
      final remaining = state.resendCooldownSeconds - 1;
      if (remaining <= 0) {
        timer.cancel();
        _cooldownTimer = null;
        state = state.copyWith(resendCooldownSeconds: 0);
      } else {
        state = state.copyWith(resendCooldownSeconds: remaining);
      }
    });
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);
