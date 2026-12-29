import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/providers/theme_mode_provider.dart';
import '../core/theme/app_theme.dart';
import 'router/app_router.dart';

/// Root widget for FinPilot AI configured with Material 3 themes and GoRouter.
class FinPilotApp extends ConsumerWidget {
  const FinPilotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      themeAnimationDuration: AppConstants.animationNormal,
      themeAnimationCurve: Curves.easeInOut,
      routerConfig: router,
    );
  }
}
