import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';

const String _kCachedCreditsPrefKey = 'acedex_cached_credits_v1';

class _TeamCredit {
  final String initials;
  final String? avatarUrl;
  final String? avatarAsset;
  final String name;
  final String role;
  final String scope;
  final List<String> tags;
  final bool isFounder;
  final bool isBetaTester;

  const _TeamCredit({
    required this.initials,
    this.avatarUrl,
    this.avatarAsset,
    required this.name,
    required this.role,
    required this.scope,
    required this.tags,
    this.isFounder = false,
    this.isBetaTester = false,
  });

  factory _TeamCredit.fromJson(Map<String, dynamic> json) {
    final rawAvatar = (json['avatarUrl'] as String?)?.trim();
    final isRemote = rawAvatar != null &&
        (rawAvatar.startsWith('http://') || rawAvatar.startsWith('https://'));
    final fallbackAsset = _fallbackAssetForName(json['name'] as String? ?? '');
    final category = (json['category'] as String?)?.trim();
    final tags = (json['tags'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return _TeamCredit(
      initials: (json['initials'] as String?)?.trim().isNotEmpty == true
          ? (json['initials'] as String).trim().toUpperCase()
          : 'AC',
      avatarUrl: isRemote ? rawAvatar : null,
      avatarAsset: isRemote ? null : fallbackAsset,
      name: (json['name'] as String?)?.trim() ?? 'Contributor',
      role: (json['role'] as String?)?.trim() ?? 'Contributor',
      scope: (json['scope'] as String?)?.trim() ?? '',
      tags: tags,
      isFounder: json['isFounder'] == true,
      isBetaTester: json['isBetaTester'] == true || category == 'beta_tester',
    );
  }

  static String? _fallbackAssetForName(String name) {
    final lower = name.toLowerCase();
    if (lower.startsWith('aymen')) return 'assets/images/team/aymen.png';
    if (lower.startsWith('dagim')) return 'assets/images/team/dagim.png';
    if (lower.startsWith('nebiyu')) return 'assets/images/team/nebiyu.png';
    if (lower.startsWith('abel')) return 'assets/images/team/abel.png';
    return null;
  }
}

const List<_TeamCredit> _defaultCredits = [
  _TeamCredit(
    initials: 'AM',
    avatarAsset: 'assets/images/team/aymen.png',
    name: 'Aymen M.',
    role: 'CEO & Lead Developer',
    scope:
        'Platform architecture across mobile, backend API, and web, alongside Economics, Biology, History, and Mathematics content.',
    tags: [
      'Mobile, API & Web',
      'Economics',
      'Biology & History',
      'Mathematics',
    ],
    isFounder: true,
  ),
  _TeamCredit(
    initials: 'DS',
    avatarAsset: 'assets/images/team/dagim.png',
    name: 'Dagim S.',
    role: 'Curriculum Contributor & Beta Tester',
    scope:
        'Authored Physics and English quick notes, unit summaries, and EUEE practice question banks, and leads early beta testing.',
    tags: ['Physics', 'English', 'Quick Notes', 'Beta Tester'],
    isBetaTester: true,
  ),
  _TeamCredit(
    initials: 'NE',
    avatarAsset: 'assets/images/team/nebiyu.png',
    name: 'Nebiyu E.',
    role: 'Curriculum Contributor',
    scope:
        'Authored Chemistry unit notes, core equations, and assessment question sets.',
    tags: ['Chemistry', 'Core Equations', 'Unit Notes', 'Assessments'],
  ),
  _TeamCredit(
    initials: 'AA',
    avatarAsset: 'assets/images/team/abel.png',
    name: 'Abel A.',
    role: 'Curriculum Contributor',
    scope:
        'Authored Geography unit summaries, key concepts, and EUEE practice questions.',
    tags: ['Geography', 'Unit Summaries', 'Key Concepts', 'EUEE Practice'],
  ),
];

/// Minimalist Bottom Sheet: About Acedex & Team Credits Fan Deck
class AboutCreditsSheet extends StatelessWidget {
  const AboutCreditsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => const AboutCreditsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final subtextColor = isDark
        ? AppColors.darkSubtext
        : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final sheetBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: lineColor)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: lineColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'About & Credits',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Semantics(
                        label: 'Close',
                        button: true,
                        child: AcedexBounceable(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: lineColor),
                            ),
                            alignment: Alignment.center,
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedCancel01,
                              color: theme.colorScheme.onSurface,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: lineColor),

            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // App identity header
                    Row(
                      children: [
                        AcedexLogo(
                          size: 28,
                          color: isDark ? Colors.white : accentColor,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Acedex Study',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              'v3.6.0',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Team & Contributors',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: subtextColor,
                      ),
                    ),
                    const SizedBox(height: 10),

                    const _TeamContributorsFanDeck(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamContributorsFanDeck extends StatefulWidget {
  const _TeamContributorsFanDeck();

  @override
  State<_TeamContributorsFanDeck> createState() =>
      _TeamContributorsFanDeckState();
}

class _TeamContributorsFanDeckState extends State<_TeamContributorsFanDeck> {
  static const Curve _springCurve = Cubic(0.34, 1.38, 0.64, 1.0);
  static const double _cardHeight = 354;
  static const double _avatarDiameter = 92;

  List<_TeamCredit> _credits = _defaultCredits;
  int _activeIndex = 0;
  double _dragDx = 0;
  Offset? _hoverTilt; // x: rotateY, y: rotateX in radians

  int get _total => _credits.length;

  @override
  void initState() {
    super.initState();
    _loadCredits();
  }

  Future<void> _loadCredits() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRaw = prefs.getString(_kCachedCreditsPrefKey);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is List && decoded.isNotEmpty) {
          final parsed = decoded
              .whereType<Map<String, dynamic>>()
              .map(_TeamCredit.fromJson)
              .toList();
          if (parsed.isNotEmpty && mounted) {
            setState(() {
              _credits = parsed;
              _activeIndex = _activeIndex.clamp(0, parsed.length - 1);
            });
          }
        }
      }
    } catch (_) {}

    try {
      final res = await ApiClient.instance
          .get(ApiEndpoints.credits, requiresAuth: false)
          .timeout(const Duration(seconds: 7));
      final data = res['data'];
      final rawItems = data is Map<String, dynamic> ? data['items'] : null;
      if (rawItems is List && rawItems.isNotEmpty) {
        final parsed = rawItems
            .whereType<Map<String, dynamic>>()
            .map(_TeamCredit.fromJson)
            .toList();
        if (parsed.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kCachedCreditsPrefKey, jsonEncode(rawItems));
          if (mounted) {
            setState(() {
              _credits = parsed;
              _activeIndex = _activeIndex.clamp(0, parsed.length - 1);
            });
          }
        }
      }
    } catch (_) {
      // Offline keeps cached/default credits cleanly
    }
  }

  void _setActiveCard(int index) {
    setState(() {
      _activeIndex = ((index % _total) + _total) % _total;
      _dragDx = 0;
      _hoverTilt = null;
    });
  }

  void _nextCard() => _setActiveCard(_activeIndex + 1);
  void _prevCard() => _setActiveCard(_activeIndex - 1);

  int _relativeOffset(int index) {
    var offset = (index - _activeIndex + _total) % _total;
    if (offset > _total ~/ 2) offset -= _total;
    return offset;
  }

  int _zPriority(int offset) {
    if (offset == 0) return 3;
    if (offset == -1 || offset == 1) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentTextColor = isDark
        ? AppColors.accentTextDark
        : AppColors.accentLight;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): _nextCard,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _prevCard,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final cardWidth = math.min(264.0, maxW - 56);
                final sideShift = ((maxW - cardWidth) * 0.42).clamp(44.0, 86.0);
                final backShift = (sideShift * 1.45).clamp(62.0, 128.0);

                // Sort back-to-front so active card always sits visually on top
                final orderedIndices = List<int>.generate(_total, (i) => i)
                  ..sort((a, b) {
                    final pa = _zPriority(_relativeOffset(a));
                    final pb = _zPriority(_relativeOffset(b));
                    return pa.compareTo(pb);
                  });

                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragDx = (_dragDx + details.delta.dx).clamp(-72.0, 72.0);
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (_dragDx < -36 || velocity < -260) {
                      _nextCard();
                    } else if (_dragDx > 36 || velocity > 260) {
                      _prevCard();
                    } else {
                      setState(() => _dragDx = 0);
                    }
                  },
                  onHorizontalDragCancel: () {
                    setState(() => _dragDx = 0);
                  },
                  child: SizedBox(
                    height: _cardHeight + 82,
                    width: double.infinity,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        for (final idx in orderedIndices)
                          _buildAnimatedFanCard(
                            context: context,
                            index: idx,
                            member: _credits[idx],
                            offset: _relativeOffset(idx),
                            cardWidth: cardWidth,
                            sideShift: sideShift,
                            backShift: backShift,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 4),

            // Prev / Dots / Next controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Semantics(
                  label: 'Previous contributor',
                  button: true,
                  child: AcedexBounceable(
                    onTap: _prevCard,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: lineColor),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowLeft01,
                        color: theme.colorScheme.onSurface,
                        size: 17,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < _total; i++)
                      GestureDetector(
                        onTap: () => _setActiveCard(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            height: 7,
                            width: i == _activeIndex ? 24 : 7,
                            decoration: BoxDecoration(
                              color: i == _activeIndex
                                  ? (isDark ? accentTextColor : accentColor)
                                  : lineColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Semantics(
                  label: 'Next contributor',
                  button: true,
                  child: AcedexBounceable(
                    onTap: _nextCard,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: lineColor),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        color: theme.colorScheme.onSurface,
                        size: 17,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedFanCard({
    required BuildContext context,
    required int index,
    required _TeamCredit member,
    required int offset,
    required double cardWidth,
    required double sideShift,
    required double backShift,
  }) {
    final isCurrent = offset == 0;

    late double targetDx;
    late double targetDy;
    late double targetAngle;
    late double targetScale;
    late double targetOpacity;

    if (offset == 0) {
      targetDx = _dragDx;
      targetDy = 52;
      targetAngle = (_dragDx / 260) * (4 * math.pi / 180);
      targetScale = _hoverTilt != null ? 1.02 : 1.0;
      targetOpacity = 1.0;
    } else if (offset == -1) {
      targetDx = -sideShift + (_dragDx * 0.18);
      targetDy = 66;
      targetAngle = -7.5 * math.pi / 180;
      targetScale = 0.92;
      targetOpacity = 0.92;
    } else if (offset == 1) {
      targetDx = sideShift + (_dragDx * 0.18);
      targetDy = 66;
      targetAngle = 7.5 * math.pi / 180;
      targetScale = 0.92;
      targetOpacity = 0.92;
    } else {
      targetDx = -backShift;
      targetDy = 76;
      targetAngle = -13.0 * math.pi / 180;
      targetScale = 0.84;
      targetOpacity = 0.68;
    }

    final duration = _dragDx != 0 || _hoverTilt != null
        ? const Duration(milliseconds: 90)
        : const Duration(milliseconds: 520);

    return Positioned(
      top: 0,
      child: _AnimatedFanPosition(
        duration: duration,
        curve: _dragDx != 0 ? Curves.easeOut : _springCurve,
        dx: targetDx,
        dy: targetDy,
        angle: targetAngle,
        scale: targetScale,
        opacity: targetOpacity,
        tilt: isCurrent ? (_hoverTilt ?? Offset.zero) : Offset.zero,
        child: Builder(
          builder: (cardContext) {
            return MouseRegion(
              onHover: isCurrent
                  ? (event) {
                      final box = cardContext.findRenderObject() as RenderBox?;
                      if (box == null) return;
                      final local = box.globalToLocal(event.position);
                      final nx = ((local.dx / cardWidth) - 0.5) * 2;
                      final ny = ((local.dy / _cardHeight) - 0.5) * 2;
                      setState(() {
                        _hoverTilt = Offset(
                          (nx.clamp(-1.0, 1.0)) * (6 * math.pi / 180),
                          (-ny.clamp(-1.0, 1.0)) * (6 * math.pi / 180),
                        );
                      });
                    }
                  : null,
              onExit: isCurrent
                  ? (_) {
                      if (_hoverTilt != null) {
                        setState(() => _hoverTilt = null);
                      }
                    }
                  : null,
              child: GestureDetector(
                onTap: () {
                  if (isCurrent) {
                    _nextCard();
                  } else {
                    _setActiveCard(index);
                  }
                },
                child: _ContributorCardSurface(
                  member: member,
                  width: cardWidth,
                  height: _cardHeight,
                  avatarDiameter: _avatarDiameter,
                  isActive: isCurrent,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AnimatedFanPosition extends StatelessWidget {
  final Duration duration;
  final Curve curve;
  final double dx;
  final double dy;
  final double angle;
  final double scale;
  final double opacity;
  final Offset tilt;
  final Widget child;

  const _AnimatedFanPosition({
    required this.duration,
    required this.curve,
    required this.dx,
    required this.dy,
    required this.angle,
    required this.scale,
    required this.opacity,
    required this.tilt,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<_FanTransformValues>(
      tween: _FanTransformTween(
        end: _FanTransformValues(
          dx: dx,
          dy: dy,
          angle: angle,
          scale: scale,
          tiltX: tilt.dy,
          tiltY: tilt.dx,
        ),
      ),
      duration: duration,
      curve: curve,
      child: child,
      builder: (context, values, childWidget) {
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(values.dx, values.dy),
            child: Transform.rotate(
              angle: values.angle,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(
                scale: values.scale,
                alignment: Alignment.bottomCenter,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0008)
                    ..rotateX(values.tiltX)
                    ..rotateY(values.tiltY),
                  child: childWidget,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FanTransformValues {
  final double dx;
  final double dy;
  final double angle;
  final double scale;
  final double tiltX;
  final double tiltY;

  const _FanTransformValues({
    required this.dx,
    required this.dy,
    required this.angle,
    required this.scale,
    required this.tiltX,
    required this.tiltY,
  });
}

class _FanTransformTween extends Tween<_FanTransformValues> {
  _FanTransformTween({required _FanTransformValues end})
    : super(begin: end, end: end);

  @override
  _FanTransformValues lerp(double t) {
    final b = begin!;
    final e = end!;
    return _FanTransformValues(
      dx: b.dx + (e.dx - b.dx) * t,
      dy: b.dy + (e.dy - b.dy) * t,
      angle: b.angle + (e.angle - b.angle) * t,
      scale: b.scale + (e.scale - b.scale) * t,
      tiltX: b.tiltX + (e.tiltX - b.tiltX) * t,
      tiltY: b.tiltY + (e.tiltY - b.tiltY) * t,
    );
  }
}

class _ContributorCardSurface extends StatelessWidget {
  final _TeamCredit member;
  final double width;
  final double height;
  final double avatarDiameter;
  final bool isActive;

  const _ContributorCardSurface({
    required this.member,
    required this.width,
    required this.height,
    required this.avatarDiameter,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentTextColor = isDark
        ? AppColors.accentTextDark
        : AppColors.accentLight;
    final accentSoftColor = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;
    final subtextColor = isDark
        ? AppColors.darkSubtext
        : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final cardSurface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final mutedSurface = isDark
        ? AppColors.darkRaised
        : AppColors.lightMutedSurface;
    final verifiedBlue = isDark
        ? const Color(0xFF38BDF8)
        : const Color(0xFF0EA5E9);

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Main Card Body
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: width,
            height: height,
            padding: const EdgeInsets.fromLTRB(18, 54, 18, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cardSurface, mutedSurface],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                width: 1.5,
                color: isActive
                    ? (isDark
                          ? accentTextColor.withValues(alpha: 0.45)
                          : accentColor.withValues(alpha: 0.45))
                    : lineColor,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isActive
                        ? (isDark ? 0.55 : 0.14)
                        : (isDark ? 0.42 : 0.08),
                  ),
                  blurRadius: isActive ? 28 : 18,
                  offset: Offset(0, isActive ? 14 : 9),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            member.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.35,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (member.isFounder) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: 'Verified Founder',
                            child: Semantics(
                              container: true,
                              label: 'Verified Founder',
                              child: Container(
                                key: const Key('verified_founder_badge'),
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: verifiedBlue,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      member.role,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accentTextColor,
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 10),
                      width: 48,
                      height: 1,
                      color: lineColor,
                    ),
                    Text(
                      member.scope,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        height: 1.48,
                        fontWeight: FontWeight.w400,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: lineColor)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final tag in member.tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: isActive ? accentSoftColor : mutedSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: isActive
                                ? null
                                : Border.all(color: lineColor),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isActive ? accentTextColor : subtextColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Overlapping Floating Avatar Medallion (-46px above top edge)
          Positioned(
            top: -(avatarDiameter / 2),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              scale: isActive ? 1.06 : 1.0,
              child: Container(
                width: avatarDiameter,
                height: avatarDiameter,
                padding: const EdgeInsets.all(5.5),
                decoration: BoxDecoration(
                  color: cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 1.5,
                    color: isActive
                        ? (isDark ? AppColors.leafHighlight : accentColor)
                        : lineColor,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.5 : 0.14,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: member.isFounder
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? const [Color(0xFF0A874E), Color(0xFF047844)]
                                : const [Color(0xFF036D3D), Color(0xFF024D2B)],
                          )
                        : null,
                    color: member.isFounder ? null : accentSoftColor,
                  ),
                  child: ClipOval(
                    child: member.avatarUrl != null
                        ? Image.network(
                            member.avatarUrl!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => Center(
                              child: Text(
                                member.initials,
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: member.isFounder
                                      ? Colors.white
                                      : accentTextColor,
                                ),
                              ),
                            ),
                          )
                        : member.avatarAsset != null
                        ? Image.asset(
                            member.avatarAsset!,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => Center(
                              child: Text(
                                member.initials,
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: member.isFounder
                                      ? Colors.white
                                      : accentTextColor,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              member.initials,
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: member.isFounder
                                    ? Colors.white
                                    : accentTextColor,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
