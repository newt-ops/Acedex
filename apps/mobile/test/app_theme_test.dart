import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/theme/app_colors.dart';
import 'package:acedex/core/theme/app_theme.dart';

void main() {
  group('Acedex AppTheme & AppColors Tests (Deep Petrol Teal Palette)', () {
    test('Core Brand Swatches have exact Petrol Teal & Lime hex definitions', () {
      expect(AppColors.accentLight, const Color(0xFF1D3D46));
      expect(AppColors.accentDark, const Color(0xFF237B86));
      expect(AppColors.accentTextDark, const Color(0xFF63D6C7));
      expect(AppColors.accentSoftLight, const Color(0xFFE4EEF1));
      expect(AppColors.accentSoftDark, const Color(0xFF16333B));
      expect(AppColors.onAccentLight, const Color(0xFFFFFFFF));
      expect(AppColors.onAccentDark, const Color(0xFFFFFFFF));
      expect(AppColors.limeHighlight, const Color(0xFFB9F442));

      expect(AppColors.lightBackground, const Color(0xFFFFFFFF));
      expect(AppColors.darkBackground, const Color(0xFF0A1114));
      expect(AppColors.lightSurface, const Color(0xFFF3F6F7));
      expect(AppColors.darkSurface, const Color(0xFF111D21));
      expect(AppColors.lightRaised, const Color(0xFFFFFFFF));
      expect(AppColors.darkRaised, const Color(0xFF18292E));
      expect(AppColors.lightText, const Color(0xFF12272D));
      expect(AppColors.darkText, const Color(0xFFF1F6F7));
      expect(AppColors.lightSecondaryText, const Color(0xFF63777E));
      expect(AppColors.darkSecondaryText, const Color(0xFF93AEB5));
      expect(AppColors.lightLine, const Color(0xFFDFE7EA));
      expect(AppColors.darkLine, const Color(0xFF233A41));
      expect(AppColors.darkRaised != AppColors.darkLine, isTrue);

      expect(AppColors.success, const Color(0xFF16A34A));
      expect(AppColors.darkSuccess, const Color(0xFF5CE179));
      expect(AppColors.warning, const Color(0xFFD97706));
      expect(AppColors.darkWarning, const Color(0xFFFBBF24));
      expect(AppColors.error, const Color(0xFFDC2626));
      expect(AppColors.darkError, const Color(0xFFF87171));
    });

    test('Light Theme has correct Deep Petrol Teal palette and Material 3 structure', () {
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, const Color(0xFF1D3D46));
      expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.primaryContainer, const Color(0xFFE4EEF1));
      expect(theme.colorScheme.tertiary, AppColors.lightAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
      expect(theme.cardTheme.color, const Color(0xFFF3F6F7));
      expect(theme.colorScheme.onSurface, const Color(0xFF12272D));
    });

    test('Dark Theme has correct Midnight Petrol palette and Material 3 structure', () {
      final theme = AppTheme.darkTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, const Color(0xFF237B86));
      expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.primaryContainer, const Color(0xFF16333B));
      expect(theme.colorScheme.onPrimaryContainer, const Color(0xFF63D6C7));
      expect(theme.colorScheme.errorContainer, AppColors.darkErrorSoft);
      expect(theme.colorScheme.tertiary, AppColors.darkAccent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0A1114));
      expect(theme.cardTheme.color, const Color(0xFF111D21));
      expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFF18292E));
      expect(theme.colorScheme.outline, const Color(0xFF233A41));
      expect(theme.colorScheme.onSurface, const Color(0xFFF1F6F7));
    });
  });
}
