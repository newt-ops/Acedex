import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/theme/app_colors.dart';
import 'package:acedex/core/theme/app_theme.dart';

void main() {
  group('Acedex AppTheme & AppColors Tests (Forest Emerald Palette)', () {
    test('Core Brand Swatches have exact Forest Emerald & Apple Neutral hex definitions', () {
      expect(AppColors.accentLight, const Color(0xFF036D3D));
      expect(AppColors.accentDark, const Color(0xFF0A874E));
      expect(AppColors.accentTextDark, const Color(0xFF34D399));
      expect(AppColors.accentSoftLight, const Color(0x14036D3D));
      expect(AppColors.accentSoftDark, const Color(0x2110B981));
      expect(AppColors.onAccentLight, const Color(0xFFFFFFFF));
      expect(AppColors.onAccentDark, const Color(0xFFFFFFFF));
      expect(AppColors.leafHighlight, const Color(0xFF10B981));

      expect(AppColors.lightBackground, const Color(0xFFF5F5F7));
      expect(AppColors.darkBackground, const Color(0xFF161412));
      expect(AppColors.lightSurface, const Color(0xFFFFFFFF));
      expect(AppColors.darkSurface, const Color(0xFF252321));
      expect(AppColors.lightRaised, const Color(0xFFFFFFFF));
      expect(AppColors.darkRaised, const Color(0xFF2E2B28));
      expect(AppColors.lightMutedSurface, const Color(0xFFF2F2F7));
      expect(AppColors.darkMutedSurface, const Color(0xFF2E2B28));
      expect(AppColors.lightText, const Color(0xFF181818));
      expect(AppColors.darkText, const Color(0xFFF5F3EC));
      expect(AppColors.lightSecondaryText, const Color(0xFF868686));
      expect(AppColors.darkSecondaryText, const Color(0xFF8C8A89));
      expect(AppColors.lightLine, const Color(0xFFE5E5EA));
      expect(AppColors.darkLine, const Color(0xFF33302C));
      expect(AppColors.darkRaised != AppColors.darkLine, isTrue);

      expect(AppColors.success, const Color(0xFF10B981));
      expect(AppColors.darkSuccess, const Color(0xFF34D399));
      expect(AppColors.warning, const Color(0xFFF59E0B));
      expect(AppColors.darkWarning, const Color(0xFFFBBF24));
      expect(AppColors.error, const Color(0xFFEF4444));
      expect(AppColors.darkError, const Color(0xFFF87171));
      expect(AppColors.info, const Color(0xFF237FA4));
    });

    test('Light Theme has correct Forest Emerald + Neutral Material 3 structure', () {
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, const Color(0xFF036D3D));
      expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.primaryContainer, const Color(0x14036D3D));
      expect(theme.colorScheme.tertiary, AppColors.lightAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF5F5F7));
      expect(theme.cardTheme.color, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.onSurface, const Color(0xFF181818));
    });

    test('Dark Theme has correct Warm Obsidian + Neutral Material 3 structure', () {
      final theme = AppTheme.darkTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, const Color(0xFF0A874E));
      expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.primaryContainer, const Color(0x2110B981));
      expect(theme.colorScheme.onPrimaryContainer, const Color(0xFF34D399));
      expect(theme.colorScheme.errorContainer, AppColors.darkErrorSoft);
      expect(theme.colorScheme.tertiary, AppColors.darkAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF161412));
      expect(theme.cardTheme.color, const Color(0xFF252321));
      expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFF2E2B28));
      expect(theme.colorScheme.outline, const Color(0xFF33302C));
      expect(theme.colorScheme.onSurface, const Color(0xFFF5F3EC));
    });
  });
}
