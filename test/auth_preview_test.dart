import 'package:finpilot_ai/auth_preview.dart';
import 'package:finpilot_ai/features/auth/domain/entities/auth_user.dart';
import 'package:finpilot_ai/features/auth/domain/repositories/auth_repository.dart';
import 'package:finpilot_ai/features/auth/presentation/auth_screens.dart';
import 'package:finpilot_ai/features/auth/presentation/auth_success_screen.dart';
import 'package:finpilot_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoopAuthRepository implements AuthRepository {
  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(null);

  @override
  AuthUser? get currentUser => null;

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthUser?> reloadCurrentUser() async => null;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthUser> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.text(label).last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Registration validates consent, password confirmation and email verification',
    (tester) async {
      await tester.pumpWidget(const AuthPreview());
      await tap(tester, 'Get Started');
      expect(find.byType(RegistrationScreen), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Priya Patel');
      await tester.enterText(fields.at(1), 'priya@example.com');
      await tester.enterText(fields.at(2), 'Example-1234');
      await tester.pump();
      expect(find.text('Strong'), findsOneWidget);
      await tester.enterText(fields.at(3), 'Different-1234');
      await tap(tester, 'Create Account');
      expect(find.text('Passwords don’t match.'), findsOneWidget);
      expect(
        find.text('Accept the Terms and Privacy Policy to continue.'),
        findsOneWidget,
      );
      await tester.enterText(fields.at(3), 'Example-1234');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tap(tester, 'Create Account');
      expect(find.byType(EmailVerificationScreen), findsOneWidget);
      expect(find.text('priya@example.com'), findsOneWidget);
      await tap(tester, 'I’ve Verified My Email');
      expect(find.byType(AuthSuccessScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets('Login, password visibility and reset flow in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(const AuthPreview());
    await tester.tap(find.byTooltip('Use dark theme'));
    await tester.pumpAndSettle();
    await tap(tester, 'Sign In');
    expect(find.byTooltip('Use light theme'), findsOneWidget);
    await tap(tester, 'Sign In');
    expect(find.text('Enter your email address.'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'priya@example.com',
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
    await tap(tester, 'Forgot Password?');
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    await tap(tester, 'Send Reset Link');
    expect(find.byType(PasswordResetConfirmationScreen), findsOneWidget);
    expect(find.text('priya@example.com'), findsOneWidget);
    await tap(tester, 'Back to Sign In');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tap(tester, 'Continue with Google');
    expect(find.byType(AuthSuccessScreen), findsOneWidget);
  });

  testWidgets('Small Android viewport scrolls with keyboard and large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final screen in const <Widget>[
      WelcomeScreen(),
      LoginScreen(),
      RegistrationScreen(),
      ForgotPasswordScreen(),
      EmailVerificationScreen(email: 'verylongemailaddress@example.com'),
      PasswordResetConfirmationScreen(
        email: 'verylongemailaddress@example.com',
      ),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_NoopAuthRepository()),
          ],
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
