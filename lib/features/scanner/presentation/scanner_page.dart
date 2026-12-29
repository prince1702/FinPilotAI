import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

/// Receipt Scanner UI shell matching Stitch "8. Receipt Scanner"
/// (Emerald Cockpit). Google ML Kit camera integration is deferred to a later
/// phase.
class ScannerPage extends ConsumerWidget {
  const ScannerPage({super.key});

  void _showPending(BuildContext context, String action) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$action will be enabled when Google ML Kit is integrated in a later phase.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Receipt scanner'),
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
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.md,
                AppSpacing.pageHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                Container(
                  height: 320,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: AppSpacing.borderRadiusHero,
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.45),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: AppSpacing.borderRadiusLg,
                        ),
                        child: Icon(
                          Icons.document_scanner_outlined,
                          size: 32,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Align receipt inside the frame',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Camera OCR activates with ML Kit in a later phase.',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ScannerActionButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () => _showPending(context, 'Gallery import'),
                    ),
                    _ScannerActionButton(
                      icon: Icons.camera_alt_rounded,
                      label: 'Capture',
                      isPrimary: true,
                      onTap: () => _showPending(context, 'Camera capture'),
                    ),
                    _ScannerActionButton(
                      icon: Icons.flash_on_outlined,
                      label: 'Flash',
                      onTap: () => _showPending(context, 'Flash toggle'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Scanning tips', style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Place the receipt flat in bright light and keep merchant name, date, and total clearly visible.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Enter manually instead',
                        variant: AppButtonVariant.secondary,
                        isExpanded: true,
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerActionButton extends StatelessWidget {
  const _ScannerActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = isPrimary ? 64.0 : 48.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: label,
          onPressed: onTap,
          style: IconButton.styleFrom(
            fixedSize: Size(size, size),
            backgroundColor: isPrimary
                ? colorScheme.primary
                : colorScheme.surfaceContainerLowest,
            foregroundColor: isPrimary
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant,
            side: isPrimary
                ? null
                : BorderSide(color: colorScheme.outlineVariant),
          ),
          icon: Icon(icon, size: isPrimary ? 28 : 22),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}
