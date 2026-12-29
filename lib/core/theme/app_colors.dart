import 'package:material_ui/material_ui.dart';

/// Semantic Obsidian & Burnished Gold color system sourced from Stitch
/// "Color Option A: Obsidian & Gold" (`FinPilot AI`).
abstract final class AppColors {
  // Hero Gradient Tokens
  static const Color heroStart = Color(0xFF141413);
  static const Color heroMid = Color(0xFF26211B);
  static const Color heroEnd = Color(0xFF4A3721);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroStart, heroMid, heroEnd],
  );

  // Brand — Light
  static const Color primaryLight = Color(0xFF8A500D);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color primaryContainerLight = Color(0xFFF7EAD9);
  static const Color onPrimaryContainerLight = Color(0xFF3D2000);

  static const Color secondaryLight = Color(0xFF57534E);
  static const Color onSecondaryLight = Color(0xFFFFFFFF);
  static const Color secondaryContainerLight = Color(0xFFEDEAE4);
  static const Color onSecondaryContainerLight = Color(0xFF292524);

  static const Color tertiaryLight = Color(0xFF78350F);
  static const Color onTertiaryLight = Color(0xFFFFFFFF);
  static const Color tertiaryContainerLight = Color(0xFFFCEAD0);
  static const Color onTertiaryContainerLight = Color(0xFF3B2000);

  // Brand — Dark
  static const Color primaryDark = Color(0xFFF0C987);
  static const Color onPrimaryDark = Color(0xFF3B2000);
  static const Color primaryContainerDark = Color(0xFF57360D);
  static const Color onPrimaryContainerDark = Color(0xFFFCEAD0);

  static const Color secondaryDark = Color(0xFFD6D3CD);
  static const Color onSecondaryDark = Color(0xFF292524);
  static const Color secondaryContainerDark = Color(0xFF33302B);
  static const Color onSecondaryContainerDark = Color(0xFFF5F4F0);

  static const Color tertiaryDark = Color(0xFFE7C07B);
  static const Color onTertiaryDark = Color(0xFF3B2000);
  static const Color tertiaryContainerDark = Color(0xFF4A3721);
  static const Color onTertiaryContainerDark = Color(0xFFFCEAD0);

  // Neutrals — Light
  static const Color backgroundLight = Color(0xFFFAF9F6);
  static const Color surfaceLowestLight = Color(0xFFFFFFFF);
  static const Color surfaceLowLight = Color(0xFFF6F4F0);
  static const Color surfaceContainerLight = Color(0xFFF2EFE9);
  static const Color surfaceHighLight = Color(0xFFEDEAE4);
  static const Color onSurfaceLight = Color(0xFF171717);
  static const Color onSurfaceVariantLight = Color(0xFF57534E);
  static const Color outlineLight = Color(0xFFA8A29E);
  static const Color outlineVariantLight = Color(0xFFE7E2D8);

  // Neutrals — Dark
  static const Color backgroundDark = Color(0xFF111110);
  static const Color surfaceLowestDark = Color(0xFF1A1917);
  static const Color surfaceLowDark = Color(0xFF201F1C);
  static const Color surfaceContainerDark = Color(0xFF282622);
  static const Color surfaceHighDark = Color(0xFF33302B);
  static const Color onSurfaceDark = Color(0xFFF5F4F0);
  static const Color onSurfaceVariantDark = Color(0xFFB8B3AA);
  static const Color outlineDark = Color(0xFF78716C);
  static const Color outlineVariantDark = Color(0xFF33302B);

  // Semantic Finance Colors
  static const Color positive = Color(0xFF15803D);
  static const Color incomeLight = positive;
  static const Color incomeDark = Color(0xFF4ADE80);

  static const Color warningLight = Color(0xFF9B4500);
  static const Color warningContainerLight = Color(0xFFFFDBCA);
  static const Color warningDark = Color(0xFFFFB68E);
  static const Color warningContainerDark = Color(0xFF763300);

  static const Color errorLight = Color(0xFFBA1A1A);
  static const Color onErrorLight = Color(0xFFFFFFFF);
  static const Color errorContainerLight = Color(0xFFFFDAD5);
  static const Color onErrorContainerLight = Color(0xFF930009);

  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color onErrorDark = Color(0xFF690004);
  static const Color errorContainerDark = Color(0xFF930009);
  static const Color onErrorContainerDark = Color(0xFFFFDAD5);

  // ColorSchemes
  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: primaryLight,
    onPrimary: onPrimaryLight,
    primaryContainer: primaryContainerLight,
    onPrimaryContainer: onPrimaryContainerLight,
    secondary: secondaryLight,
    onSecondary: onSecondaryLight,
    secondaryContainer: secondaryContainerLight,
    onSecondaryContainer: onSecondaryContainerLight,
    tertiary: tertiaryLight,
    onTertiary: onTertiaryLight,
    tertiaryContainer: tertiaryContainerLight,
    onTertiaryContainer: onTertiaryContainerLight,
    error: errorLight,
    onError: onErrorLight,
    errorContainer: errorContainerLight,
    onErrorContainer: onErrorContainerLight,
    surface: surfaceLowestLight,
    onSurface: onSurfaceLight,
    onSurfaceVariant: onSurfaceVariantLight,
    outline: outlineLight,
    outlineVariant: outlineVariantLight,
    surfaceContainerLowest: surfaceLowestLight,
    surfaceContainerLow: surfaceLowLight,
    surfaceContainer: surfaceContainerLight,
    surfaceContainerHigh: surfaceHighLight,
    surfaceContainerHighest: outlineVariantLight,
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: primaryDark,
    onPrimary: onPrimaryDark,
    primaryContainer: primaryContainerDark,
    onPrimaryContainer: onPrimaryContainerDark,
    secondary: secondaryDark,
    onSecondary: onSecondaryDark,
    secondaryContainer: secondaryContainerDark,
    onSecondaryContainer: onSecondaryContainerDark,
    tertiary: tertiaryDark,
    onTertiary: onTertiaryDark,
    tertiaryContainer: tertiaryContainerDark,
    onTertiaryContainer: onTertiaryContainerDark,
    error: errorDark,
    onError: onErrorDark,
    errorContainer: errorContainerDark,
    onErrorContainer: onErrorContainerDark,
    surface: surfaceLowestDark,
    onSurface: onSurfaceDark,
    onSurfaceVariant: onSurfaceVariantDark,
    outline: outlineDark,
    outlineVariant: outlineVariantDark,
    surfaceContainerLowest: surfaceLowestDark,
    surfaceContainerLow: surfaceLowDark,
    surfaceContainer: surfaceContainerDark,
    surfaceContainerHigh: surfaceHighDark,
    surfaceContainerHighest: outlineVariantDark,
  );
}
