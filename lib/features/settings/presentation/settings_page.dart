import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_paths.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

/// Settings & Profile screen matching Stitch "10. Settings & Profile"
/// (Emerald Cockpit), with working live ThemeMode switching and navigation
/// shortcuts to secondary screens.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _showPendingFeature(BuildContext context, String label) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$label will be available in an upcoming phase.')),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.lg,
                AppSpacing.pageHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                Text(
                  'Settings & profile',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                // Profile Header Card
                AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'FP',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local Profile',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Sign in will be enabled with Firebase',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: AppSpacing.borderRadiusPill,
                        ),
                        child: Text(
                          'Offline',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Appearance', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Theme Mode', style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Choose how ${AppConstants.appName} looks on your device.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              label: Text('System'),
                              icon: Icon(Icons.brightness_auto_outlined),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (selection) {
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Planning & reports', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.pie_chart_outline_rounded,
                        title: 'Budget management',
                        subtitle: 'Monthly spending limits',
                        onTap: () => context.push(RoutePaths.budgets),
                      ),
                      const Divider(height: 1),
                      _SettingsRow(
                        icon: Icons.savings_outlined,
                        title: 'Savings goals',
                        subtitle: 'Targets and progress',
                        onTap: () => context.push(RoutePaths.goals),
                      ),
                      const Divider(height: 1),
                      _SettingsRow(
                        icon: Icons.analytics_outlined,
                        title: 'Analytics & reports',
                        subtitle: 'Cashflow and category breakdown',
                        onTap: () => context.go(RoutePaths.analytics),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Accounts & security', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _SettingsRow(
                        icon: Icons.account_balance_outlined,
                        title: 'Linked accounts',
                        subtitle: '0 connected',
                        onTap: () =>
                            _showPendingFeature(context, 'Linked accounts'),
                      ),
                      const Divider(height: 1),
                      _SettingsRow(
                        icon: Icons.fingerprint_rounded,
                        title: 'Biometric unlock',
                        subtitle: 'Not configured',
                        onTap: () =>
                            _showPendingFeature(context, 'Biometric unlock'),
                      ),
                      const Divider(height: 1),
                      _SettingsRow(
                        icon: Icons.notifications_outlined,
                        title: 'Notifications',
                        subtitle: 'Alerts and reminders',
                        onTap: () => context.push(RoutePaths.notifications),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                // Keep auth entry point debug-only until Phase 4D account
                // isolation prevents exposing unassigned local Drift data.
                if (kDebugMode)
                  AppButton(
                    label: 'Account sign-in (Debug)',
                    variant: AppButtonVariant.secondary,
                    isExpanded: true,
                    onPressed: () => context.push(RoutePaths.welcome),
                  )
                else
                  AppButton(
                    label: 'Sign in (Coming soon)',
                    variant: AppButtonVariant.secondary,
                    isExpanded: true,
                    onPressed: () =>
                        _showPendingFeature(context, 'Authentication'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: AppSpacing.borderRadiusSm,
        ),
        child: Icon(
          icon,
          size: AppSpacing.iconMd,
          color: colorScheme.primary,
        ),
      ),
      title: Text(title, style: theme.textTheme.labelLarge),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}
