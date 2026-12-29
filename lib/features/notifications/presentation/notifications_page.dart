import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../shared/widgets/empty_state_view.dart';

/// Notifications screen matching Stitch "9. Notifications" (Emerald Cockpit).
/// Displays clean empty state until real budget/AI alerts are generated.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () {
              final isDark = theme.brightness == Brightness.dark;
              ref
                  .read(themeModeProvider.notifier)
                  .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
            icon: const Icon(Icons.contrast_rounded),
          ),
        ],
      ),
      body: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: EmptyStateView(
            icon: Icons.notifications_off_outlined,
            title: "You're all caught up",
            subtitle:
                'Budget alerts, deposit updates, and AI Pilot tips will appear here once active.',
          ),
        ),
      ),
    );
  }
}
