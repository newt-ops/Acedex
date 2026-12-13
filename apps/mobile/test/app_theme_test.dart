import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/theme/app_colors.dart';
import 'package:acedex/core/theme/app_theme.dart';

void main() {
  group('Acedex AppTheme & AppColors Tests (Forest Emerald Palette)', () {
    test('Core Brand Swatches have exact Forest Emerald & Warm Ivory hex definitions', () {
      expect(AppColors.accentLight, const Color(0xFF036D3D));
      expect(AppColors.accentDark, const Color(0xFF0A874E));
      expect(AppColors.accentTextDark, const Color(0xFF4ADE80));
      expect(AppColors.accentSoftLight, const Color(0xFFE5F0E7));
      expect(AppColors.accentSoftDark, const Color(0xFF123121));
      expect(AppColors.onAccentLight, const Color(0xFFF4FDF7));
      expect(AppColors.onAccentDark, const Color(0xFFF4FDF7));
      expect(AppColors.leafHighlight, const Color(0xFF4ADE80));

      expect(AppColors.lightBackground, const Color(0xFFFCFBF8));
      expect(AppColors.darkBackground, const Color(0xFF080F0B));
      expect(AppColors.lightSurface, const Color(0xFFEEF1EC));
      expect(AppColors.darkSurface, const Color(0xFF0F1A14));
      expect(AppColors.lightRaised, const Color(0xFFFFFFFF));
      expect(AppColors.darkRaised, const Color(0xFF16261E));
      expect(AppColors.lightText, const Color(0xFF111C16));
      expect(AppColors.darkText, const Color(0xFFF2F6F3));
      expect(AppColors.lightSecondaryText, const Color(0xFF5D665D));
      expect(AppColors.darkSecondaryText, const Color(0xFF93A89B));
      expect(AppColors.lightLine, const Color(0xFFDFE5DF));
      expect(AppColors.darkLine, const Color(0xFF1F3428));
      expect(AppColors.darkRaised != AppColors.darkLine, isTrue);

      expect(AppColors.success, const Color(0xFF22864A));
      expect(AppColors.darkSuccess, const Color(0xFF4ADE80));
      expect(AppColors.warning, const Color(0xFFDF911A));
      expect(AppColors.darkWarning, const Color(0xFFFBBF24));
      expect(AppColors.error, const Color(0xFFCC2827));
      expect(AppColors.darkError, const Color(0xFFF87171));
      expect(AppColors.info, const Color(0xFF237FA4));
    });

    test('Light Theme has correct Forest Emerald palette and Material 3 structure', () {
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, const Color(0xFF036D3D));
      expect(theme.colorScheme.onPrimary, const Color(0xFFF4FDF7));
      expect(theme.colorScheme.primaryContainer, const Color(0xFFE5F0E7));
      expect(theme.colorScheme.tertiary, AppColors.lightAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFFCFBF8));
      expect(theme.cardTheme.color, const Color(0xFFEEF1EC));
      expect(theme.colorScheme.onSurface, const Color(0xFF111C16));
    });

    test('Dark Theme has correct Midnight Forest Obsidian palette and Material 3 structure', () {
      final theme = AppTheme.darkTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, const Color(0xFF0A874E));
      expect(theme.colorScheme.onPrimary, const Color(0xFFF4FDF7));
      expect(theme.colorScheme.primaryContainer, const Color(0xFF123121));
      expect(theme.colorScheme.onPrimaryContainer, const Color(0xFF4ADE80));
      expect(theme.colorScheme.errorContainer, AppColors.darkErrorSoft);
      expect(theme.colorScheme.tertiary, AppColors.darkAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF080F0B));
      expect(theme.cardTheme.color, const Color(0xFF0F1A14));
      expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFF16261E));
      expect(theme.colorScheme.outline, const Color(0xFF1F3428));
      expect(theme.colorScheme.onSurface, const Color(0xFFF2F6F3));
    });
  });
}
