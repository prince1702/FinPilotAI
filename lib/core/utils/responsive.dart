import 'package:material_ui/material_ui.dart';

import '../constants/app_spacing.dart';

/// Lightweight responsive layout helpers tailored for Android phones and tablets.
abstract final class Responsive {
  static const double compactBreakpoint = 360;
  static const double mediumBreakpoint = 600;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= mediumBreakpoint;

  static EdgeInsets horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= mediumBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    }
    if (width < compactBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: AppSpacing.md);
    }
    return const EdgeInsets.symmetric(horizontal: AppSpacing.lg);
  }
}
