import 'dart:async';

import 'package:finpilot_ai/app/router/app_router.dart';
import 'package:finpilot_ai/app/router/route_paths.dart';
import 'package:finpilot_ai/core/theme/app_theme.dart';
import 'package:finpilot_ai/features/auth/domain/entities/auth_failure.dart';
import 'package:finpilot_ai/features/auth/domain/entities/auth_user.dart';
import 'package:finpilot_ai/features/auth/domain/repositories/auth_repository.dart';
import 'package:finpilot_ai/features/auth/presentation/auth_screens.dart';
import 'package:finpilot_ai/features/auth/presentation/auth_success_screen.dart';
import 'package:finpilot_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? user;
  AuthFailure? nextFailure;
  bool verifiedOnReload = true;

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
    if (nextFailure != null) throw nextFailure!;
    user = AuthUser(
      uid: 'uid_test',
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
    if (nextFailure != null) throw nextFailure!;
    user = AuthUser(
      uid: 'uid_reg',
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
    if (nextFailure != null) throw nextFailure!;
    user = const AuthUser(
      uid: 'uid_google',
      email: 'priya.google@example.com',
      displayName: 'Priya Google',
      emailVerified: true,
      providerIds: ['google.com'],
    );
    _controller.add(user);
    return user!;
  }

  @override
  Future<void> sendEmailVerification() async {
    if (nextFailure != null) throw nextFailure!;
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    if (user == null) return null;
    user = AuthUser(
      uid: user!.uid,
      email: user!.email,
      displayName: user!.displayName,
      emailVerified: verifiedOnReload,
      providerIds: user!.providerIds,
    );
    _controller.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (nextFailure != null) throw nextFailure!;
  }

  @override
  Future<void> signOut() async {
    if (nextFailure != null) throw nextFailure!;
    user = null;
    _controller.add(null);
  }
}

Future<ProviderContainer> _pumpAuthRouter(
  WidgetTester tester,
  _FakeAuthRepository repo,
  String initialPath,
) async {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(container.dispose);

  final router = container.read(appRouterProvider);
  router.go(initialPath);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  Future<void> tapText(WidgetTester tester, String label) async {
    final target = find.text(label).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Authenticated login routes to isolated AuthSuccessScreen without dashboard access',
    (tester) async {
      final repo = _FakeAuthRepository();
      addTearDown(repo.dispose);

      await _pumpAuthRouter(tester, repo, RoutePaths.welcome);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tapText(tester, 'Sign In');
      expect(find.byType(LoginScreen), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'priya@example.com');
      await tester.enterText(fields.at(1), 'Password123');
      await tapText(tester, 'Sign In');

      expect(find.byType(AuthSuccessScreen), findsOneWidget);
      expect(find.text('Isolated • No local data assigned'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Available Balance'), findsNothing);

      await tapText(tester, 'Sign Out');
      expect(find.byType(WelcomeScreen), findsOneWidget);
    },
  );

  testWidgets('Registration, email verification and password reset flows',
      (tester) async {
    final repo = _FakeAuthRepository();
    addTearDown(repo.dispose);

    await _pumpAuthRouter(tester, repo, RoutePaths.register);
    expect(find.byType(RegistrationScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Priya Patel');
    await tester.enterText(fields.at(1), 'priya@example.com');
    await tester.enterText(fields.at(2), 'Example-1234');
    await tester.enterText(fields.at(3), 'Example-1234');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tapText(tester, 'Create Account');
    expect(find.byType(EmailVerificationScreen), findsOneWidget);
    expect(find.text('priya@example.com'), findsOneWidget);

    await tapText(tester, 'I’ve Verified My Email');
    expect(find.byType(AuthSuccessScreen), findsOneWidget);
    expect(find.text('Email verified'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Forgot password screen navigates to non-enumerating confirmation',
      (tester) async {
    final repo = _FakeAuthRepository();
    addTearDown(repo.dispose);

    await _pumpAuthRouter(tester, repo, RoutePaths.forgotPassword);
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'nobody@example.com');
    await tapText(tester, 'Send Reset Link');
    expect(find.byType(PasswordResetConfirmationScreen), findsOneWidget);
    expect(
      find.textContaining('If an account matches the email below'),
      findsOneWidget,
    );
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Non-string route extra does not crash auth routes',
      (tester) async {
    final repo = _FakeAuthRepository();
    addTearDown(repo.dispose);

    final container = await _pumpAuthRouter(tester, repo, RoutePaths.welcome);
    final router = container.read(appRouterProvider);

    router.go(RoutePaths.forgotPassword, extra: 12345);
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    router.go(RoutePaths.verifyEmail, extra: {'email': 'bad'});
    await tester.pumpAndSettle();
    expect(find.byType(EmailVerificationScreen), findsOneWidget);

    router.go(RoutePaths.resetConfirmation, extra: 999);
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetConfirmationScreen), findsOneWidget);
  });

  testWidgets(
      'EmailVerificationScreen stays on screen if sign-out fails on Back',
      (tester) async {
    final repo = _FakeAuthRepository();
    addTearDown(repo.dispose);
    repo.user = const AuthUser(
      uid: 'uid_unverified',
      email: 'priya@example.com',
      emailVerified: false,
    );

    await _pumpAuthRouter(tester, repo, RoutePaths.verifyEmail);
    repo.nextFailure = const AuthFailure(
      'Unable to sign out right now. Please try again.',
      authCode: AuthFailureCode.unknown,
    );

    await tapText(tester, 'Back to Sign In');
    expect(find.byType(EmailVerificationScreen), findsOneWidget);
    expect(find.text('Unable to sign out right now. Please try again.'),
        findsOneWidget);
  });
}
