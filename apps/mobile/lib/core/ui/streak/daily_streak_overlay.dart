import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';
import '../buttons/acedex_button.dart';
import 'streak_burst_overlay.dart';
import 'streak_flame_animation.dart';

/// Flagora-inspired daily streak celebration modal (zero glow, translucent
/// bottom-rising Acedex emerald gradient shadow scrim).
///
/// Choreographs 6 smooth stages:
/// 1. Modal card entrance (`0ms`)
/// 2. Flame ignition (`160ms`)
/// 3. Odometer roll + `DAY STREAK!` label lift (`420ms`)
/// 4. 7-day horizontal connector bar fill (`680ms`)
/// 5. Today node pulse ring + stroke-drawn checkmark (`960ms`)
/// 6. Headline, `+5 AC` reward pill & `Continue` button (`1060ms`)
class DailyStreakOverlay extends StatefulWidget {
  final int currentStreak;
  final int coinsAwarded;
  final List<bool> weekDays; // 7 entries ending today
  final List<String> weekLabels;

  const DailyStreakOverlay({
    super.key,
    required this.currentStreak,
    this.coinsAwarded = 5,
    this.weekDays = const [false, false, false, false, false, false, true],
    this.weekLabels = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
  });

  static Future<void> show(
    BuildContext context, {
    required int currentStreak,
    int coinsAwarded = 5,
    List<bool>? weekDays,
    List<String>? weekLabels,
  }) {
    HapticFeedback.mediumImpact();
    final safeWeek = (weekDays != null && weekDays.length == 7)
        ? weekDays
        : List<bool>.generate(7, (i) => i == 6);
    final safeLabels = (weekLabels != null && weekLabels.length == 7)
        ? weekLabels
        : _buildRollingWeekLabels();

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Daily Streak',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, _) => DailyStreakOverlay(
        currentStreak: currentStreak,
        coinsAwarded: coinsAwarded,
        weekDays: safeWeek,
        weekLabels: safeLabels,
      ),
      transitionBuilder: (ctx, anim, _, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        );
      },
    );
  }

  static List<String> _buildRollingWeekLabels() {
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayIdx = DateTime.now().weekday - 1; // 0=Mon..6=Sun
    return List<String>.generate(7, (i) => names[(todayIdx - (6 - i) + 7) % 7]);
  }

  @override
  State<DailyStreakOverlay> createState() => _DailyStreakOverlayState();
}

class _DailyStreakOverlayState extends State<DailyStreakOverlay>
    with TickerProviderStateMixin {
  final List<Timer> _timers = [];
  final GlobalKey _ctaKey = GlobalKey();

  bool _stepCard = false;
  bool _stepFlame = false;
  bool _stepOdometer = false;
  bool _stepConnector = false;
  bool _stepToday = false;
  bool _stepFooter = false;
  bool _celebrating = false;
  Offset _burstOrigin = Offset.zero;

  late final AnimationController _ringCtrl;
  late final AnimationController _checkCtrl;
  late final AnimationController _burstCtrl;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scheduleChoreography();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clearTimers();
      _stepCard = true;
      _stepFlame = true;
      _stepOdometer = true;
      _stepConnector = true;
      _stepToday = true;
      _stepFooter = true;
      _checkCtrl.value = 1.0;
    }
  }

  void _clearTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _after(int ms, VoidCallback fn) {
    _timers.add(
      Timer(Duration(milliseconds: ms), () {
        if (!mounted) return;
        fn();
      }),
    );
  }

  void _scheduleChoreography() {
    _after(20, () => setState(() => _stepCard = true));
    _after(160, () => setState(() => _stepFlame = true));
    _after(420, () => setState(() => _stepOdometer = true));
    _after(680, () => setState(() => _stepConnector = true));
    _after(960, () {
      setState(() => _stepToday = true);
      _ringCtrl.forward(from: 0);
      _checkCtrl.forward(from: 0);
    });
    _after(1040, () => setState(() => _stepFooter = true));
  }

  void _onContinue() {
    if (_celebrating) return;
    HapticFeedback.mediumImpact();

    final box = _ctaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final pos = box.localToGlobal(Offset.zero);
      _burstOrigin = Offset(pos.dx + box.size.width / 2, pos.dy + box.size.height / 2);
    } else {
      final size = MediaQuery.sizeOf(context);
      _burstOrigin = Offset(size.width / 2, size.height * 0.72);
    }

    setState(() => _celebrating = true);
    _burstCtrl.forward(from: 0);

    _after(520, () {
      Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _clearTimers();
    _ringCtrl.dispose();
    _checkCtrl.dispose();
    _burstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;

    final prevStreak = widget.currentStreak > 1 ? widget.currentStreak - 1 : 0;

    return PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Translucent bottom-rising emerald gradient shadow scrim (zero glow/blur)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: isDark ? 0.50 : 0.30),
                    Colors.black.withValues(alpha: isDark ? 0.66 : 0.46),
                    Color.lerp(Colors.black, accent, isDark ? 0.34 : 0.42)!
                        .withValues(alpha: isDark ? 0.88 : 0.80),
                  ],
                  stops: const [0.0, 0.56, 1.0],
                ),
              ),
            ),

            // Centered Floating Celebration Card
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    opacity: _stepCard ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 360),
                      curve: const Cubic(0.34, 1.32, 0.64, 1.0),
                      scale: _stepCard ? 1.0 : 0.93,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 364),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: lineColor, width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.38 : 0.14,
                                ),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Animated Flame + Odometer Roll
                              Center(
                                child: StreakFlameAnimation(
                                  streakCount: widget.currentStreak,
                                  previousStreakCount: prevStreak,
                                  size: 176,
                                  animate: !disableAnim,
                                  ignited: _stepFlame,
                                  odometerRolled: _stepOdometer,
                                  celebrateBounce: _celebrating,
                                ),
                              ),

                              const SizedBox(height: 2),

                              // DAY STREAK! eyebrow
                              AnimatedOpacity(
                                duration: const Duration(milliseconds: 280),
                                opacity: _stepOdometer ? 1.0 : 0.0,
                                child: AnimatedSlide(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutCubic,
                                  offset: _stepOdometer
                                      ? Offset.zero
                                      : const Offset(0, 0.25),
                                  child: Text(
                                    'DAY STREAK!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.6,
                                      color: accentText,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // 7-day rolling track with animated connector line & today pulse ring
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: mutedBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: lineColor),
                                ),
                                child: Stack(
                                  children: [
                                    // Horizontal connector line sitting behind the 7 day nodes
                                    Positioned(
                                      left: 22,
                                      right: 22,
                                      bottom: 14,
                                      height: 3.5,
                                      child: Row(
                                        children: List.generate(6, (segIdx) {
                                          final leftDone = widget.weekDays[segIdx];
                                          final rightDone = widget.weekDays[segIdx + 1];
                                          final shouldFill = leftDone && rightDone;
                                          final isTodaySeg = segIdx == 5 && rightDone;
                                          return Expanded(
                                            child: Container(
                                              color: lineColor,
                                              alignment: Alignment.centerLeft,
                                              child: AnimatedFractionallySizedBox(
                                                duration: const Duration(milliseconds: 420),
                                                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                                                widthFactor: shouldFill
                                                    ? (isTodaySeg && !_stepConnector
                                                        ? 0.0
                                                        : 1.0)
                                                    : 0.0,
                                                child: Container(color: accent),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                    ),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: List.generate(7, (idx) {
                                        final isToday = idx == 6;
                                        final isDone = isToday
                                            ? (widget.weekDays[idx] && _stepToday)
                                            : widget.weekDays[idx];

                                        return Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              widget.weekLabels[idx],
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: isToday
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: isToday
                                                    ? accentText
                                                    : (isDone
                                                        ? theme.colorScheme.onSurface
                                                        : subtext),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            SizedBox(
                                              width: 32,
                                              height: 32,
                                              child: Stack(
                                                alignment: Alignment.center,
                                                clipBehavior: Clip.none,
                                                children: [
                                                  if (isToday)
                                                    AnimatedBuilder(
                                                      animation: _ringCtrl,
                                                      builder: (_, _) {
                                                        final v = _ringCtrl.value;
                                                        if (v <= 0 || v >= 1) {
                                                          return const SizedBox.shrink();
                                                        }
                                                        final e = const Cubic(
                                                          0.16,
                                                          1.0,
                                                          0.3,
                                                          1.0,
                                                        ).transform(v);
                                                        return Transform.scale(
                                                          scale: 0.95 + 0.62 * e,
                                                          child: Container(
                                                            width: 32,
                                                            height: 32,
                                                            decoration: BoxDecoration(
                                                              shape: BoxShape.circle,
                                                              border: Border.all(
                                                                color: accent.withValues(
                                                                  alpha: (1.0 - e) * 0.85,
                                                                ),
                                                                width: 2,
                                                              ),
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  AnimatedContainer(
                                                    duration: const Duration(
                                                      milliseconds: 260,
                                                    ),
                                                    curve: Curves.easeOutCubic,
                                                    width: 30,
                                                    height: 30,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: isDone
                                                          ? accent
                                                          : cardBg,
                                                      border: Border.all(
                                                        color: isDone
                                                            ? accent
                                                            : (isToday
                                                                ? accent.withValues(
                                                                    alpha: 0.45,
                                                                  )
                                                                : lineColor),
                                                        width: isToday && !isDone
                                                            ? 1.5
                                                            : 1.0,
                                                      ),
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: isToday && isDone
                                                        ? AnimatedBuilder(
                                                            animation: _checkCtrl,
                                                            builder: (_, _) =>
                                                                CustomPaint(
                                                              size: const Size(15, 15),
                                                              painter:
                                                                  _StrokeCheckPainter(
                                                                progress:
                                                                    _checkCtrl.value,
                                                                color: Colors.white,
                                                                strokeWidth: 2.8,
                                                              ),
                                                            ),
                                                          )
                                                        : (isDone
                                                            ? const Icon(
                                                                Icons.check_rounded,
                                                                size: 15,
                                                                color: Colors.white,
                                                              )
                                                            : null),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Headline + Coin Pill
                              AnimatedOpacity(
                                duration: const Duration(milliseconds: 300),
                                opacity: _stepFooter ? 1.0 : 0.0,
                                child: AnimatedSlide(
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutCubic,
                                  offset: _stepFooter
                                      ? Offset.zero
                                      : const Offset(0, 0.2),
                                  child: Column(
                                    children: [
                                      Text(
                                        widget.currentStreak == 1
                                            ? '1-Day Streak'
                                            : '${widget.currentStreak}-Day Streak',
                                        key: const Key('daily_streak_title'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.5,
                                          color: theme.colorScheme.onSurface,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      if (widget.coinsAwarded > 0) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accentSoft,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: accent.withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              HugeIcon(
                                                icon: HugeIcons.strokeRoundedCoins01,
                                                size: 15,
                                                color: accent,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                '+${widget.coinsAwarded} AC',
                                                key: const Key('daily_streak_reward'),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: accentText,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Primary Continue CTA
                              AcedexButton(
                                key: _ctaKey,
                                label: _celebrating ? 'Streak Active!' : 'Continue',
                                onPressed: _onContinue,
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

            // Flat zero-glow emerald celebration confetti burst on Continue
            Positioned.fill(
              child: StreakBurstOverlay(
                progress: _burstCtrl,
                origin: _burstOrigin,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StrokeCheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _StrokeCheckPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 2.6,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.52)
      ..lineTo(size.width * 0.41, size.height * 0.77)
      ..lineTo(size.width * 0.85, size.height * 0.25);

    final metric = path.computeMetrics().first;
    final extracted = metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(extracted, paint);
  }

  @override
  bool shouldRepaint(covariant _StrokeCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
