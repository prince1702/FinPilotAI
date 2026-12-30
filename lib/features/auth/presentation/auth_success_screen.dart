import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_paths.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import 'auth_components.dart';
import 'providers/auth_providers.dart';

/// Temporary isolated post-authentication screen for Phase 4B verification.
///
/// Intentionally does NOT query Drift or navigate to the financial dashboard
/// until per-user data ownership and account isolation are implemented in
/// Phase 4D.
class AuthSuccessScreen extends ConsumerWidget {
  const AuthSuccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(currentAuthUserProvider);
    final authState = ref.watch(authControllerProvider);
    final isSigningOut = authState.activeAction == AuthActionType.signOut;
    final verifiedColor = theme.brightness == Brightness.dark
        ? AppColors.incomeDark
        : AppColors.incomeLight;

    Future<void> handleSignOut() async {
      final signedOut = await ref.read(authControllerProvider.notifier).signOut();
      if (signedOut && context.mounted) {
        context.go(RoutePaths.welcome);
      }
    }

    return PopScope(
      canPop: false,
      child: AuthLayout(
        showBackButton: false,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                user?.initials ?? 'FP',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const AuthHeading(
            'Signed In',
            description:
                'Authentication succeeded in an isolated session. Local financial records remain hidden until account isolation is completed.',
            center: true,
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: AppSpacing.borderRadiusLg,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user?.displayName?.trim().isNotEmpty == true) ...[
                  Text('Name', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 2),
                  Text(user!.displayName!, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text('Email', style: theme.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? 'Unavailable',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(
                      user?.emailVerified == true
                          ? Icons.verified_rounded
                          : Icons.hourglass_bottom_rounded,
                      size: 18,
                      color: user?.emailVerified == true
                          ? verifiedColor
                          : colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      user?.emailVerified == true
                          ? 'Email verified'
                          : 'Email not verified',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: user?.emailVerified == true
                            ? verifiedColor
                            : colors.primary,
                      ),
                    ),
                  ],
                ),
                if (user != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Session status', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Isolated • No local data assigned',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (authState.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AuthFeedbackBanner(message: authState.errorMessage!),
          ],
          const SizedBox(height: AppSpacing.xl),
          AuthFeedbackBanner(
            isError: false,
            message:
                'Phase 4B safety guard: Your dashboard and existing Drift transactions are intentionally not accessible from this authenticated test screen.',
          ),
          const SizedBox(height: AppSpacing.xl),
          if (user != null && !user.emailVerified) ...[
            AuthAction(
              'Verify Email',
              authState.isBusy
                  ? null
                  : () => context.go(
                        RoutePaths.verifyEmail,
                        extra: user.email,
                      ),
              secondary: true,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AuthAction(
            'Sign Out',
            authState.isBusy ? null : handleSignOut,
            busy: isSigningOut,
          ),
        ],
      ),
    ),
    );
  }
}
