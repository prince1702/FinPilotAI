import 'package:material_ui/material_ui.dart';

/// Consistent spacing, padding, and border-radius tokens matching
/// Stitch "FinPilot AI — Emerald Cockpit".
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pageHorizontal = 20; // Stitch page-x
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double radiusSm = 8;
  static const double radiusMd = 12; // Inputs & icon containers
  static const double radiusLg = 16; // Standard cards & sheets
  static const double radiusXl = 20;
  static const double radiusHero = 24; // Hero balance card (Stitch 2xl)
  static const double radiusPill = 9999;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: pageHorizontal,
    vertical: lg,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
  static const EdgeInsets heroPadding = EdgeInsets.all(xl);

  static const BorderRadius borderRadiusSm =
      BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius borderRadiusMd =
      BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius borderRadiusLg =
      BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius borderRadiusXl =
      BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius borderRadiusHero =
      BorderRadius.all(Radius.circular(radiusHero));
  static const BorderRadius borderRadiusPill =
      BorderRadius.all(Radius.circular(radiusPill));

  static const double iconXs = 16;
  static const double iconSm = 18;
  static const double iconMd = 20;
  static const double iconLg = 28;
  static const double iconXl = 48;

  static const double maxContentWidth = 600;
}
