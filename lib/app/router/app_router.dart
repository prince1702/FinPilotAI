import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/presentation/analytics_page.dart';
import '../../features/assistant/presentation/assistant_page.dart';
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
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
