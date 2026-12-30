import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/analytics_page.dart';
import '../../features/assistant/presentation/assistant_page.dart';
import '../../features/auth/presentation/auth_screens.dart';
import '../../features/auth/presentation/auth_success_screen.dart';
import '../../features/budgets/presentation/budgets_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/goals/presentation/goals_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/scanner/presentation/scanner_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/transactions/presentation/add_transaction_page.dart';
import '../../features/transactions/presentation/transactions_page.dart';
import '../../shared/widgets/app_scaffold_shell.dart';
import 'route_paths.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: RoutePaths.dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.dashboard,
                name: RouteNames.dashboard,
                builder: (context, state) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.transactions,
                name: RouteNames.transactions,
                builder: (context, state) => const TransactionsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.assistant,
                name: RouteNames.assistant,
                builder: (context, state) => const AssistantPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.analytics,
                name: RouteNames.analytics,
                builder: (context, state) => const AnalyticsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.settings,
                name: RouteNames.settings,
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.addTransaction,
        name: RouteNames.addTransaction,
        builder: (context, state) {
          final typeParam = state.uri.queryParameters['type'];
          final editId = state.uri.queryParameters['id'];
          final initialType = typeParam == 'income'
              ? TransactionType.income
              : TransactionType.expense;
          return AddTransactionPage(
            initialType: initialType,
            transactionId: editId,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.budgets,
        name: RouteNames.budgets,
        builder: (context, state) => const BudgetsPage(),
      ),
      GoRoute(
        path: RoutePaths.goals,
        name: RouteNames.goals,
        builder: (context, state) => const GoalsPage(),
      ),
      GoRoute(
        path: RoutePaths.scanner,
        name: RouteNames.scanner,
        builder: (context, state) => const ScannerPage(),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
      // Authentication flow (Phase 4B) — isolated from dashboard until Phase 4D
      GoRoute(
        path: RoutePaths.welcome,
        name: RouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        builder: (context, state) => const RegistrationScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => ForgotPasswordScreen(
          email: state.extra is String ? state.extra! as String : '',
        ),
      ),
      GoRoute(
        path: RoutePaths.verifyEmail,
        name: RouteNames.verifyEmail,
        builder: (context, state) => EmailVerificationScreen(
          email: state.extra is String ? state.extra! as String : '',
        ),
      ),
      GoRoute(
        path: RoutePaths.resetConfirmation,
        name: RouteNames.resetConfirmation,
        builder: (context, state) => PasswordResetConfirmationScreen(
          email: state.extra is String ? state.extra! as String : '',
        ),
      ),
      GoRoute(
        path: RoutePaths.authSuccess,
        name: RouteNames.authSuccess,
        builder: (context, state) => const AuthSuccessScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
