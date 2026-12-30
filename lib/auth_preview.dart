import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/router/route_paths.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/entities/auth_user.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/auth_screens.dart';
import 'features/auth/presentation/auth_success_screen.dart';
import 'features/auth/presentation/providers/auth_providers.dart';

/// Run with `flutter run -t lib/auth_preview.dart` to review the design flow
/// using an isolated in-memory preview repository.
void main() => runApp(const AuthPreview());

class AuthPreview extends StatefulWidget {
  const AuthPreview({super.key});

  @override
  State<AuthPreview> createState() => _AuthPreviewState();
}

class _AuthPreviewState extends State<AuthPreview> {
  ThemeMode mode = ThemeMode.system;
  late final _repo = _PreviewAuthRepository();
  late final router = GoRouter(
    initialLocation: RoutePaths.welcome,
    routes: [
      GoRoute(
        path: RoutePaths.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        builder: (_, _) => const RegistrationScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        builder: (_, state) =>
            ForgotPasswordScreen(email: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: RoutePaths.verifyEmail,
        builder: (_, state) =>
            EmailVerificationScreen(email: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: RoutePaths.resetConfirmation,
        builder: (_, state) => PasswordResetConfirmationScreen(
          email: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: RoutePaths.authSuccess,
        builder: (_, _) => const AuthSuccessScreen(),
      ),
    ],
  );

  @override
  void dispose() {
    router.dispose();
    _repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(_repo)],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'FinPilot AI • Authentication preview',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          routerConfig: router,
          builder: (context, child) => AuthThemeControl(
            onToggle: () => setState(() {
              mode = Theme.of(context).brightness == Brightness.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
            }),
            child: child!,
          ),
        ),
      );
}

class _PreviewAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;

  void dispose() => _controller.close();

  void _emit(AuthUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final user = AuthUser(
      uid: 'preview-user',
      email: email,
      displayName: 'Preview User',
      emailVerified: true,
      providerIds: const ['password'],
    );
    _emit(user);
    return user;
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final user = AuthUser(
      uid: 'preview-user',
      email: email,
      displayName: fullName,
      emailVerified: false,
      providerIds: const ['password'],
    );
    _emit(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    const user = AuthUser(
      uid: 'preview-google',
      email: 'preview@example.com',
      displayName: 'Preview Google User',
      emailVerified: true,
      providerIds: ['google.com'],
    );
    _emit(user);
    return user;
  }

  @override
  Future<void> sendEmailVerification() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final current = _user;
    if (current == null) return null;
    final verified = AuthUser(
      uid: current.uid,
      email: current.email,
      displayName: current.displayName,
      emailVerified: true,
      providerIds: current.providerIds,
    );
    _emit(verified);
    return verified;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _emit(null);
  }
}
