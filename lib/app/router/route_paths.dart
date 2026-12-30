/// Centralized route paths and names for GoRouter navigation.
abstract final class RoutePaths {
  // Primary 4-tab shell routes
  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String assistant = '/assistant';
  static const String settings = '/settings';

  // Secondary pushed / modal routes (all 10 Stitch screens wired)
  static const String addTransaction = '/transactions/add';
  static const String budgets = '/budgets';
  static const String goals = '/goals';
  static const String analytics = '/analytics';
  static const String scanner = '/scanner';
  static const String notifications = '/notifications';

  // Authentication routes (Phase 4B)
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';
  static const String resetConfirmation = '/reset-confirmation';
  static const String authSuccess = '/auth-success';
}

abstract final class RouteNames {
  static const String dashboard = 'dashboard';
  static const String transactions = 'transactions';
  static const String assistant = 'assistant';
  static const String settings = 'settings';

  static const String addTransaction = 'addTransaction';
  static const String budgets = 'budgets';
  static const String goals = 'goals';
  static const String analytics = 'analytics';
  static const String scanner = 'scanner';
  static const String notifications = 'notifications';

  static const String welcome = 'welcome';
  static const String login = 'login';
  static const String register = 'register';
  static const String forgotPassword = 'forgotPassword';
  static const String verifyEmail = 'verifyEmail';
  static const String resetConfirmation = 'resetConfirmation';
  static const String authSuccess = 'authSuccess';
}
