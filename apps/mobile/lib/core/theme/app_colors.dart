import 'package:flutter/material.dart';

/// Acedex Canonical Design Palette (Forest Emerald & Warm Ivory System)
///
/// Light Mode Primary (`temari.et` CIE Lab tokens):
/// - Primary: lab(40.0013% -36.9774 19.1113) -> #036D3D (Deep Forest Emerald)
/// - Primary Foreground: #F4FDF7
/// - Background Canvas: #FCFBF8 (Warm Ivory Paper)
/// - Raised Card Surface: #FFFFFF
/// - Secondary / Surface: #EEF1EC (Soft Sage Stone)
/// - Accent Soft Tint: #E5F0E7 (Mint-Sage Tint)
/// - Text: #111C16 (Deep Forest Charcoal)
/// - Muted Text: #5D665D
///
/// Dark Mode (Midnight Forest Obsidian & Leaf Emerald):
/// - Primary Fill: #0A874E (Vibrant Emerald, White #F4FDF7 label AA 4.85:1)
/// - Accent Text: #4ADE80 (Fresh Leaf Emerald, 9.8:1 AAA on #0F1A14)
/// - Background: #080F0B | Surface: #0F1A14 | Raised: #16261E | Line: #1F3428
abstract class AppColors {
  // --- Core Brand Swatches ---
  static const Color accentLight = Color(0xFF036D3D);
  static const Color accentDark = Color(0xFF0A874E);
  static const Color accentTextDark = Color(0xFF4ADE80);
  static const Color accentSoftLight = Color(0xFFE5F0E7);
  static const Color accentSoftDark = Color(0xFF123121);
  static const Color onAccentLight = Color(0xFFF4FDF7);
  static const Color onAccentDark = Color(0xFFF4FDF7);

  // Semantic Primary Aliases (Forest Emerald Family)
  static const Color emerald = Color(0xFF036D3D);
  static const Color emeraldDeep = Color(0xFF024D2B);
  static const Color emeraldSoft = Color(0xFFE5F0E7);
  static const Color accent = Color(0xFF036D3D);

  // Highlight & Category Accents
  static const Color leafHighlight = Color(0xFF4ADE80);
  static const Color limeHighlight = Color(0xFF4ADE80);
  static const Color lavenderPastel = Color(0xFFE2EDE5);
  static const Color lavenderSoft = Color(0xFFE5F0E7);
  static const Color lavenderDarkSoft = Color(0xFF123121);
  static const Color mintPastel = Color(0xFF22864A);
  static const Color mintSoft = Color(0xFFE5F5E9);
  static const Color mintDarkSoft = Color(0xFF132B1D);
  static const Color peachPastel = Color(0xFFDF911A);
  static const Color peachSoft = Color(0xFFFEF3D6);
  static const Color peachDarkSoft = Color(0xFF2C2111);

  // --- Light Mode Tokens (Warm Ivory & Deep Forest Emerald) ---
  static const Color lightBackground = Color(0xFFFCFBF8);
  static const Color lightSurface = Color(0xFFEEF1EC);
  static const Color lightRaised = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF036D3D);
  static const Color lightPrimaryHover = Color(0xFF02532E);
  static const Color lightAccent = Color(0xFF036D3D);
  static const Color lightAccentSoft = Color(0xFFE5F0E7);
  static const Color lightOnAccent = Color(0xFFF4FDF7);
  static const Color lightText = Color(0xFF111C16);
  static const Color lightSecondaryText = Color(0xFF5D665D);
  static const Color lightSubtext = Color(0xFF5D665D);
  static const Color lightLine = Color(0xFFDFE5DF);
  static const Color lightBorder = Color(0xFFDFE5DF);

  // --- Dark Mode Tokens (Midnight Forest Obsidian & Emerald) ---
  static const Color darkBackground = Color(0xFF080F0B);
  static const Color darkSurface = Color(0xFF0F1A14);
  static const Color darkRaised = Color(0xFF16261E);
  static const Color darkPrimary = Color(0xFF0A874E);
  static const Color darkPrimaryHover = Color(0xFF0C9C5B);
  static const Color darkAccent = Color(0xFF0A874E);
  static const Color darkAccentText = Color(0xFF4ADE80);
  static const Color darkAccentSoft = Color(0xFF123121);
  static const Color darkOnAccent = Color(0xFFF4FDF7);
  static const Color darkText = Color(0xFFF2F6F3);
  static const Color darkSecondaryText = Color(0xFF93A89B);
  static const Color darkSubtext = Color(0xFF93A89B);
  static const Color darkMutedIcon = Color(0xFF6C8476);
  static const Color darkLine = Color(0xFF1F3428);
  static const Color darkBorder = Color(0xFF1F3428);
  static const Color darkSkeletonBone = Color(0xFF1A2B22);

  // --- Harmonized Hero Gradient Stops ---
  static const List<Color> lightHeroGradient = [
    Color(0xFFFFFFFF),
    Color(0xFFF3F8F4),
    Color(0xFFE5F0E7),
  ];
  static const List<Color> darkHeroGradient = [
    Color(0xFF0B1510),
    Color(0xFF102118),
    Color(0xFF153123),
  ];
  static const List<Color> emeraldBannerGradient = [
    Color(0xFF047844),
    Color(0xFF024E2B),
  ];

  // --- Semantic State Feedback Tokens ---
  static const Color success = Color(0xFF22864A);
  static const Color successContainer = Color(0xFFE5F5E9);
  static const Color darkSuccess = Color(0xFF4ADE80);
  static const Color darkSuccessSoft = Color(0xFF132B1D);

  static const Color warning = Color(0xFFDF911A);
  static const Color warningContainer = Color(0xFFFEF3D6);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkWarningSoft = Color(0xFF2C2111);

  static const Color error = Color(0xFFCC2827);
  static const Color errorContainer = Color(0xFFFDECEC);
  static const Color lightErrorSoft = Color(0xFFFDECEC);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkErrorSoft = Color(0xFF311517);

  static const Color info = Color(0xFF237FA4);
  static const Color infoContainer = Color(0xFFE6F4FA);
  static const Color darkInfo = Color(0xFF38BDF8);
}
