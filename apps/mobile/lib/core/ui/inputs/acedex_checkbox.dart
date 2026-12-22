import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';

/// Reusable custom zero-glow checkbox for Acedex Mobile.
///
/// Mirrors the clean rounded-square design of Acedex Console's AcedexCheckbox
/// with crisp hairline border, smooth fill transition, and spring check pop.
class AcedexCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final double size;
  final bool enabled;
  final String? semanticLabel;

  const AcedexCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.size = 22,
    this.enabled = true,
    this.semanticLabel,
  });

  void _handleTap() {
    if (!enabled || onChanged == null) return;
    HapticFeedback.selectionClick();
    onChanged!(!value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final fillIdle = AppColors.cardBackground(context);
    final isInteractive = enabled && onChanged != null;

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: value ? accent : fillIdle,
        borderRadius: BorderRadius.circular((size * 0.30).clamp(5.0, 8.0)),
        border: Border.all(color: value ? accent : lineColor, width: 1.6),
      ),
      alignment: Alignment.center,
      child: AnimatedScale(
        scale: value ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 170),
        curve: Curves.easeOutBack,
        child: Icon(
          Icons.check_rounded,
          size: size * 0.68,
          color: Colors.white,
        ),
      ),
    );

    final control = Semantics(
      checked: value,
      enabled: isInteractive,
      label: semanticLabel ?? label,
      child: Opacity(
        opacity: isInteractive ? 1.0 : 0.5,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isInteractive ? _handleTap : null,
          child: label == null
              ? box
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    box,
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label!,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    return control;
  }
}
