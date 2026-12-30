import 'dart:async';

import 'package:finpilot_ai/features/auth/domain/entities/auth_failure.dart';
import 'package:finpilot_ai/features/auth/domain/entities/auth_user.dart';
import 'package:finpilot_ai/features/auth/domain/repositories/auth_repository.dart';
import 'package:finpilot_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? user;
  AuthFailure? nextFailure;
  int signInCalls = 0;
  int registerCalls = 0;
  int googleCalls = 0;
  int verificationCalls = 0;
  int resetCalls = 0;
  Completer<AuthUser>? pendingSignIn;

  void dispose() => _controller.close();

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => user;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    if (pendingSignIn != null) return pendingSignIn!.future;
    if (nextFailure != null) throw nextFailure!;
    user = AuthUser(
      uid: 'uid_1',
      email: email,
      displayName: 'Priya Patel',
      emailVerified: true,
      providerIds: const ['password'],
    );
    _controller.add(user);
    return user!;
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    if (nextFailure != null) throw nextFailure!;
    user = AuthUser(
      uid: 'uid_2',
      email: email,
      displayName: fullName,
      emailVerified: false,
      providerIds: const ['password'],
    );
    _controller.add(user);
    return user!;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    googleCalls++;
    if (nextFailure != null) throw nextFailure!;
    user = const AuthUser(
      uid: 'uid_g',
      email: 'google@example.com',
      displayName: 'Google User',
      emailVerified: true,
      providerIds: ['google.com'],
    );
    _controller.add(user);
    return user!;
  }

  @override
  Future<void> sendEmailVerification() async {
    verificationCalls++;
    if (nextFailure != null) throw nextFailure!;
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    if (nextFailure != null) throw nextFailure!;
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetCalls++;
    if (nextFailure != null) throw nextFailure!;
  }

  @override
  Future<void> signOut() async {
    if (nextFailure != null) throw nextFailure!;
    user = null;
    _controller.add(null);
  }
}

void main() {
  late _MockAuthRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _MockAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
  });

  tearDown(() {
    container.dispose();
    repo.dispose();
  });

  test('login success returns user and clears errors', () async {
    final controller = container.read(authControllerProvider.notifier);
    final result = await controller.signIn(
      email: 'priya@example.com',
      password: 'Password123',
    );
    expect(result?.uid, 'uid_1');
    expect(container.read(authControllerProvider).isBusy, isFalse);
    expect(container.read(authControllerProvider).errorMessage, isNull);
  });

  test('login failure exposes safe error message', () async {
    repo.nextFailure = const AuthFailure(
      'Incorrect email or password. Please check your details and try again.',
      authCode: AuthFailureCode.invalidCredentials,
    );
    final result = await container.read(authControllerProvider.notifier).signIn(
          email: 'priya@example.com',
          password: 'WrongPassword1',
        );
    expect(result, isNull);
    expect(
      container.read(authControllerProvider).errorMessage,
      contains('Incorrect email or password'),
    );
  });

  test('prevents duplicate concurrent sign-in submissions', () async {
    repo.pendingSignIn = Completer<AuthUser>();
    final controller = container.read(authControllerProvider.notifier);

    final first = controller.signIn(
      email: 'priya@example.com',
      password: 'Password123',
    );
    final second = controller.signIn(
      email: 'priya@example.com',
      password: 'Password123',
    );

    expect(await second, isNull);
    expect(repo.signInCalls, 1);

    repo.pendingSignIn!.complete(
      const AuthUser(
        uid: 'uid_1',
        email: 'priya@example.com',
        emailVerified: true,
      ),
    );
    expect((await first)?.uid, 'uid_1');
  });

  test('registration starts resend cooldown and reports info', () async {
    final controller = container.read(authControllerProvider.notifier);
    final user = await controller.register(
      fullName: 'Priya Patel',
      email: 'priya@example.com',
      password: 'Password123',
    );
    expect(user?.emailVerified, isFalse);
    final state = container.read(authControllerProvider);
    expect(state.resendCooldownSeconds, greaterThan(0));
    expect(state.infoMessage, isNotNull);

    // Resend blocked while cooldown active
    final resent = await controller.resendVerificationEmail();
    expect(resent, isFalse);
    expect(repo.verificationCalls, 0);
  });

  test('Google Sign-In cancellation does not show an error banner', () async {
    repo.nextFailure = const AuthFailure(
      'Google sign-in was cancelled.',
      authCode: AuthFailureCode.googleSignInCancelled,
    );
    final user = await container
        .read(authControllerProvider.notifier)
        .signInWithGoogle();
    expect(user, isNull);
    expect(container.read(authControllerProvider).errorMessage, isNull);
    expect(repo.googleCalls, 1);
  });

  test('email verification check handles unverified and verified states',
      () async {
    final controller = container.read(authControllerProvider.notifier);
    repo.user = const AuthUser(
      uid: 'uid_2',
      email: 'priya@example.com',
      emailVerified: false,
    );

    final unverified = await controller.checkEmailVerified();
    expect(unverified, isNull);
    expect(
      container.read(authControllerProvider).errorMessage,
      contains('not verified'),
    );

    repo.user = const AuthUser(
      uid: 'uid_2',
      email: 'priya@example.com',
      emailVerified: true,
    );
    final verified = await controller.checkEmailVerified();
    expect(verified?.emailVerified, isTrue);
  });

  test('password reset avoids revealing whether an account exists', () async {
    repo.nextFailure = const AuthFailure(
      'Invalid credentials',
      authCode: AuthFailureCode.invalidCredentials,
    );
    final ok = await container
        .read(authControllerProvider.notifier)
        .sendPasswordReset('unknown@example.com');
    expect(ok, isTrue);
    expect(container.read(authControllerProvider).errorMessage, isNull);
    expect(
      container.read(authControllerProvider).infoMessage,
      contains('If an account exists'),
    );
  });
}
