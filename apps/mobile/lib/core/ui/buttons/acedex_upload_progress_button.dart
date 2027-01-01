import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';

enum AcedexUploadButtonStatus {
  idle,
  progress,
  done,
  error,
}

/// Zero-glow morphing Upload Photo button matching the web `ButtonToProgress` primitive:
/// Pill button -> thin horizontal progress bar with live `%` -> emerald `Uploaded ✓`.
class AcedexUploadProgressButton extends StatelessWidget {
  final String label;
  final String doneLabel;
  final String errorLabel;
  final AcedexUploadButtonStatus status;
  /// 0.0 to 1.0
  final double progress;
  final VoidCallback? onPressed;

  const AcedexUploadProgressButton({
    super.key,
    this.label = 'Upload Photo',
    this.doneLabel = 'Uploaded',
    this.errorLabel = 'Retry Upload',
    required this.status,
    this.progress = 0.0,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final accentText =
        isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final trackBg =
        isDark ? const Color(0xFF2E2B28) : const Color(0xFFDCE3DF);
    final errorColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    final clamped = progress.clamp(0.0, 1.0);
    final pct = (clamped * 100).round();
    final isProgress = status == AcedexUploadButtonStatus.progress;
    final isDone = status == AcedexUploadButtonStatus.done;
    final isError = status == AcedexUploadButtonStatus.error;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: isProgress ? null : onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 380),
            curve: const Cubic(0.32, 0.72, 0, 1),
            height: isProgress ? 10 : 42,
            width: isProgress ? 200 : double.infinity,
            decoration: BoxDecoration(
              color: isProgress
                  ? trackBg
                  : isDone
                  ? accentSoft
                  : isError
                  ? errorColor.withValues(alpha: isDark ? 0.16 : 0.10)
                  : surface,
              borderRadius: BorderRadius.circular(999),
              border: isProgress
                  ? null
                  : Border.all(
                      color: isDone
                          ? accent.withValues(alpha: 0.45)
                          : isError
                          ? errorColor.withValues(alpha: 0.45)
                          : line,
                      width: 1,
                    ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isProgress)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: clamped,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: isProgress ? 0.0 : 1.0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isDone) ...[
                        Icon(Icons.check_rounded, size: 16, color: accentText),
                        const SizedBox(width: 6),
                        Text(
                          doneLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: accentText,
                          ),
                        ),
                      ] else if (isError) ...[
                        Icon(Icons.refresh_rounded, size: 15, color: errorColor),
                        const SizedBox(width: 6),
                        Text(
                          errorLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: errorColor,
                          ),
                        ),
                      ] else ...[
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedUpload01,
                          color: theme.colorScheme.onSurface,
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: isProgress ? 18 : 0,
          alignment: Alignment.bottomCenter,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: isProgress ? 1.0 : 0.0,
            child: Text(
              '$pct%',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isDark ? AppColors.darkSubtext : AppColors.lightSubtext,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
