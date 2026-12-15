import 'package:flutter/material.dart';

/// Acedex Color System — Adopting ZSecret Learn Neutral Apple Surfaces + Disciplined Forest Emerald Accent
///
/// Follows the 90 / 9 / 1 usage ratio:
/// - ~90% Pure neutral Apple light (`#F5F5F7` canvas, `#FFFFFF` cards, `#E5E5EA` hairlines)
///   and ZSecret warm-charcoal dark (`#161412` canvas, `#252321` cards, `#33302C` hairlines).
/// - ~9% Neutral inset fills (`#F2F2F7` light / `#2E2B28` dark) and restrained 9%–12% icon tints.
/// - ~1% High-intent brand emerald (`#036D3D` light / `#0A874E` fill + `#10B981`/`#4ADE80` dark accent)
///   reserved strictly for primary CTAs, active nav states, active toggles, verified status, and progress fills.
abstract class AppColors {
  // --- Core Brand Swatches ---
  static const Color accentLight = Color(0xFF036D3D);
  static const Color accentDark = Color(0xFF0A874E);
  static const Color accentTextDark = Color(0xFF34D399);
  static const Color accentSoftLight = Color(0x14036D3D); // ~8% neutral-safe emerald tint
  static const Color accentSoftDark = Color(0x2110B981); // ~13% dark emerald tint
  static const Color onAccentLight = Color(0xFFFFFFFF);
  static const Color onAccentDark = Color(0xFFFFFFFF);

  // Semantic Primary Aliases
  static const Color emerald = Color(0xFF036D3D);
  static const Color emeraldDeep = Color(0xFF024D2B);
  static const Color emeraldSoft = Color(0x14036D3D);
  static const Color accent = Color(0xFF036D3D);

  // Highlight & Category Accents
  static const Color leafHighlight = Color(0xFF10B981);
  static const Color limeHighlight = Color(0xFF10B981);
  static const Color lavenderPastel = Color(0xFF5E5CE6);
  static const Color lavenderSoft = Color(0x145E5CE6);
  static const Color lavenderDarkSoft = Color(0x215E5CE6);
  static const Color mintPastel = Color(0xFF10B981);
  static const Color mintSoft = Color(0x1410B981);
  static const Color mintDarkSoft = Color(0x2110B981);
  static const Color peachPastel = Color(0xFFDF911A);
  static const Color peachSoft = Color(0xFFFEF3D6);
  static const Color peachDarkSoft = Color(0xFF2C2111);

  // --- Light Mode Tokens (ZSecret Learn Apple Neutral Light) ---
  static const Color lightBackground = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightRaised = Color(0xFFFFFFFF);
  static const Color lightMutedSurface = Color(0xFFF2F2F7);
  static const Color lightPrimary = Color(0xFF036D3D);
  static const Color lightPrimaryHover = Color(0xFF02532E);
  static const Color lightAccent = Color(0xFF036D3D);
  static const Color lightAccentSoft = Color(0x14036D3D);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF181818);
  static const Color lightSecondaryText = Color(0xFF868686);
  static const Color lightSubtext = Color(0xFF868686);
  static const Color lightLine = Color(0xFFE5E5EA);
  static const Color lightBorder = Color(0xFFE5E5EA);

  // --- Dark Mode Tokens (ZSecret Learn Warm Neutral Obsidian) ---
  static const Color darkBackground = Color(0xFF161412);
  static const Color darkSurface = Color(0xFF252321);
  static const Color darkRaised = Color(0xFF2E2B28);
  static const Color darkMutedSurface = Color(0xFF2E2B28);
  static const Color darkPrimary = Color(0xFF0A874E);
  static const Color darkPrimaryHover = Color(0xFF0C9C5B);
  static const Color darkAccent = Color(0xFF0A874E);
  static const Color darkAccentText = Color(0xFF34D399);
  static const Color darkAccentSoft = Color(0x2110B981);
  static const Color darkOnAccent = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFFF5F3EC);
  static const Color darkSecondaryText = Color(0xFF8C8A89);
  static const Color darkSubtext = Color(0xFF8C8A89);
  static const Color darkMutedIcon = Color(0xFF6E6C6A);
  static const Color darkLine = Color(0xFF33302C);
  static const Color darkBorder = Color(0xFF33302C);
  static const Color darkSkeletonBone = Color(0xFF2C2A27);

  // --- Neutral Card Surfaces (zero full-card green wash) ---
  static const List<Color> lightHeroGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFFFFFFF),
    Color(0xFFFAFAFC),
  ];
  static const List<Color> darkHeroGradient = [
    Color(0xFF252321),
    Color(0xFF252321),
    Color(0xFF2B2825),
  ];
  static const List<Color> emeraldBannerGradient = [
    Color(0xFF047844),
    Color(0xFF024E2B),
  ];

  // --- Semantic State Feedback Tokens ---
  static const Color success = Color(0xFF10B981);
  static const Color successContainer = Color(0x1710B981);
  static const Color darkSuccess = Color(0xFF34D399);
  static const Color darkSuccessSoft = Color(0x2110B981);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFEF3D6);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkWarningSoft = Color(0xFF2C2111);

  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFDECEC);
  static const Color lightErrorSoft = Color(0xFFFDECEC);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkErrorSoft = Color(0xFF311517);

  static const Color info = Color(0xFF237FA4);
  static const Color infoContainer = Color(0xFFE6F4FA);
  static const Color darkInfo = Color(0xFF38BDF8);

  // --- ZSecret-Style Dynamic Context Resolvers ---
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color appBackground(BuildContext context) =>
      isDark(context) ? darkBackground : lightBackground;

  static Color cardBackground(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color mutedSurface(BuildContext context) =>
      isDark(context) ? darkMutedSurface : lightMutedSurface;

  static Color primary(BuildContext context) =>
      isDark(context) ? darkPrimary : lightPrimary;

  static Color primaryText(BuildContext context) =>
      isDark(context) ? darkText : lightText;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? darkSubtext : lightSubtext;

  static Color border(BuildContext context) =>
      isDark(context) ? darkLine : lightLine;

  static Color divider(BuildContext context) =>
      isDark(context) ? const Color(0xFF2C2A27) : lightLine;
}
