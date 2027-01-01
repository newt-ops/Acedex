import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';

enum AcedexToastType {
  success,
  warning,
  error,
  info,
}

/// Full-Width Integrated Header Toast Notification
///
/// Slides down cleanly into the top header slot (`64px + status bar`),
/// matching [AcedexHeaderBar]'s bottom `24px` radius with zero glow.
class AcedexToast {
  static OverlayEntry? _currentEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    AcedexToastType type = AcedexToastType.info,
    Duration duration = const Duration(milliseconds: 3200),
    VoidCallback? onTap,
  }) {
    // Replace any active toast immediately so rapid actions stay crisp.
    dismiss();

    final overlay = Overlay.maybeOf(context, rootOverlay: true) ??
        Overlay.maybeOf(context);
    if (overlay == null) return;

    final widgetKey = GlobalKey<_AcedexToastWidgetState>();
    late final OverlayEntry entry;

    void removeEntry() {
      if (_currentEntry == entry) {
        _dismissTimer?.cancel();
        _dismissTimer = null;
        _currentEntry = null;
      }
      if (entry.mounted) {
        entry.remove();
      }
    }

    entry = OverlayEntry(
      builder: (context) => _AcedexToastWidget(
        key: widgetKey,
        message: message,
        title: title,
        type: type,
        duration: duration,
        onTap: () {
          removeEntry();
          onTap?.call();
        },
        onDismiss: removeEntry,
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    HapticFeedback.lightImpact();

    _dismissTimer = Timer(duration, () {
      final state = widgetKey.currentState;
      if (state != null && state.mounted) {
        state.dismissAnimated();
      } else {
        removeEntry();
      }
    });
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    final entry = _currentEntry;
    _currentEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _AcedexToastWidget extends StatefulWidget {
  final String message;
  final String? title;
  final AcedexToastType type;
  final Duration duration;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _AcedexToastWidget({
    super.key,
    required this.message,
    this.title,
    required this.type,
    required this.duration,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  State<_AcedexToastWidget> createState() => _AcedexToastWidgetState();
}

class _AcedexToastWidgetState extends State<_AcedexToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<Offset> _offsetAnimation;
  late final Animation<double> _fadeAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 290),
      reverseDuration: const Duration(milliseconds: 220),
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _slideController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _slideController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  Future<void> dismissAnimated() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    await _slideController.reverse();
    if (mounted) {
      widget.onDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    final (Color iconColor, List<List<dynamic>> iconData) = switch (widget.type) {
      AcedexToastType.success => (
          isDark ? AppColors.darkSuccess : AppColors.success,
          HugeIcons.strokeRoundedCheckmarkCircle02,
        ),
      AcedexToastType.warning => (
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          HugeIcons.strokeRoundedAlert02,
        ),
      AcedexToastType.error => (
          isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
          HugeIcons.strokeRoundedCancelCircle,
        ),
      AcedexToastType.info => (
          isDark ? AppColors.accentTextDark : AppColors.accentLight,
          HugeIcons.strokeRoundedInformationCircle,
        ),
    };

    const bottomRadius = BorderRadius.vertical(bottom: Radius.circular(24));

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _offsetAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Dismissible(
            key: const Key('acedex_toast_dismiss'),
            direction: DismissDirection.up,
            onDismissed: (_) => widget.onDismiss(),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () async {
                  await dismissAnimated();
                  widget.onTap();
                },
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: 64 + topPadding),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground(context),
                    borderRadius: bottomRadius,
                    border: Border(
                      bottom: BorderSide(
                        color: AppColors.border(context),
                        width: 1.0,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
                        blurRadius: 16,
                        spreadRadius: 0,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: topPadding + 10,
                      bottom: 14,
                      left: 16,
                      right: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: isDark ? 0.16 : 0.12),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: iconData,
                            color: iconColor,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.title != null &&
                                  widget.title!.trim().isNotEmpty) ...[
                                Text(
                                  widget.title!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    height: 1.2,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 1.5),
                              ],
                              Text(
                                widget.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.25,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.86),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          tooltip: 'Dismiss',
                          onPressed: dismissAnimated,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.48),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
