import 'package:flutter/material.dart';

/// Acedex Canonical Design Palette (Deep Petrol Teal, Cool Mist & Lime System)
///
/// Primary Brand Anchor:
/// - Light Mode: Deep Petrol Teal (#1D3D46) on Cool Alabaster (#FFFFFF) & Mist (#F3F6F7)
/// - Dark Mode: Midnight Petrol (#0A1114 / #111D21) with Luminous Teal (#237B86) & Seafoam (#63D6C7)
///
/// Secondary & Category Accents:
/// - Electric Lime Highlight: #B9F442 (energy underline, progress dots, active spark)
/// - Soft Pastel Trio: Lavender (#DCD0FA / #E8E1FA), Mint (#5CE179 / #E2F8E9), Peach (#FBEEDC)
///
/// Contrast Verification (WCAG 2.1):
/// - Light Primary (#1D3D46) with White Label: ~11.8:1 (AAA)
/// - Light Text (#12272D) on Surface (#F3F6F7): ~13.9:1 (AAA)
/// - Dark Primary (#237B86) with White Label: ~5.05:1 (AA)
/// - Dark Accent Text (#63D6C7) on Surface (#111D21): ~9.8:1 (AAA)
abstract class AppColors {
  // --- Core Brand Swatches ---
  static const Color accentLight = Color(0xFF1D3D46);
  static const Color accentDark = Color(0xFF237B86);
  static const Color accentTextDark = Color(0xFF63D6C7);
  static const Color accentSoftLight = Color(0xFFE4EEF1);
  static const Color accentSoftDark = Color(0xFF16333B);
  static const Color onAccentLight = Color(0xFFFFFFFF);
  static const Color onAccentDark = Color(0xFFFFFFFF);

  // Semantic Primary Aliases (Petrol Teal Family)
  static const Color petrol = Color(0xFF1D3D46);
  static const Color petrolDeep = Color(0xFF142B32);
  static const Color petrolSoft = Color(0xFFE4EEF1);
  static const Color accent = Color(0xFF1D3D46);

  // Reference Secondary Highlights & Pastel Category Trio
  static const Color limeHighlight = Color(0xFFB9F442);
  static const Color lavenderPastel = Color(0xFFDCD0FA);
  static const Color lavenderSoft = Color(0xFFE8E1FA);
  static const Color lavenderDarkSoft = Color(0xFF241E38);
  static const Color mintPastel = Color(0xFF5CE179);
  static const Color mintSoft = Color(0xFFE2F8E9);
  static const Color mintDarkSoft = Color(0xFF132B1D);
  static const Color peachPastel = Color(0xFFF6D5B0);
  static const Color peachSoft = Color(0xFFFBEEDC);
  static const Color peachDarkSoft = Color(0xFF2C2118);

  // --- Light Mode Tokens ---
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF3F6F7);
  static const Color lightRaised = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF1D3D46);
  static const Color lightPrimaryHover = Color(0xFF142B32);
  static const Color lightAccent = Color(0xFF1D3D46);
  static const Color lightAccentSoft = Color(0xFFE4EEF1);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF12272D);
  static const Color lightSecondaryText = Color(0xFF63777E);
  static const Color lightSubtext = Color(0xFF63777E);
  static const Color lightLine = Color(0xFFDFE7EA);
  static const Color lightBorder = Color(0xFFDFE7EA);

  // --- Dark Mode Tokens (Midnight Petrol & Seafoam) ---
  static const Color darkBackground = Color(0xFF0A1114);
  static const Color darkSurface = Color(0xFF111D21);
  static const Color darkRaised = Color(0xFF18292E);
  static const Color darkPrimary = Color(0xFF237B86);
  static const Color darkPrimaryHover = Color(0xFF2A8E9A);
  static const Color darkAccent = Color(0xFF237B86);
  static const Color darkAccentText = Color(0xFF63D6C7);
  static const Color darkAccentSoft = Color(0xFF16333B);
  static const Color darkOnAccent = Color(0xFFFFFFFF);
  static const Color darkText = Color(0xFFF1F6F7);
  static const Color darkSecondaryText = Color(0xFF93AEB5);
  static const Color darkSubtext = Color(0xFF93AEB5);
  static const Color darkMutedIcon = Color(0xFF6D8991);
  static const Color darkLine = Color(0xFF233A41);
  static const Color darkBorder = Color(0xFF233A41);
  static const Color darkSkeletonBone = Color(0xFF1E3137);

  // --- Harmonized Hero Gradient Stops ---
  static const List<Color> lightHeroGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFF1F6F8),
    Color(0xFFE4EEF1),
  ];
  static const List<Color> darkHeroGradient = [
    Color(0xFF101E23),
    Color(0xFF152A31),
    Color(0xFF1D3D46),
  ];
  static const List<Color> petrolBannerGradient = [
    Color(0xFF1D3D46),
    Color(0xFF152E35),
  ];

  // --- Semantic State Feedback Tokens ---
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFE2F8E9);
  static const Color darkSuccess = Color(0xFF5CE179);
  static const Color darkSuccessSoft = Color(0xFF132B1D);

  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFBEEDC);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkWarningSoft = Color(0xFF2C2118);

  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color lightErrorSoft = Color(0xFFFEE2E2);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkErrorSoft = Color(0xFF31151B);

  static const Color info = Color(0xFF1D3D46);
  static const Color infoContainer = Color(0xFFE4EEF1);
  static const Color darkInfo = Color(0xFF63D6C7);
}
