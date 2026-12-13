import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/inputs/acedex_theme_toggle.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../../onboarding/widgets/numeric_keypad.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';

/// Full-Screen Apple-Style PIN Lock Authentication Screen
///
/// Features Forest Emerald curved sheet architecture, 3-way header theme
/// glider, interactive account switcher, 6-slot morphing peek-to-dot PIN track
/// with gliding focus ring & verification energy wave, tactile numeric keypad
/// with complete software keyboard suppression, and spring error shake.
class LoginPinScreen extends StatefulWidget {
  final String phone;
  final AuthService? authService;
  final BiometricAuthService? biometricService;

  const LoginPinScreen({
    super.key,
    required this.phone,
    this.authService,
    this.biometricService,
  });

  @override
  State<LoginPinScreen> createState() => _LoginPinScreenState();
}

class _LoginPinScreenState extends State<LoginPinScreen>
    with TickerProviderStateMixin {
  late final AuthService _authService;
  late final BiometricAuthService _biometricService;
  String _pin = '';
  int _peekIndex = -1;
  Timer? _peekTimer;
  bool _isLoading = false;
  bool _isScanningBiometric = false;
  String? _errorMessage;
  int _errorAttempts = 0;

  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;
  late final AnimationController _verifyWaveController;

  bool get _isBusy => _isLoading || _isScanningBiometric;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _biometricService = widget.biometricService ?? BiometricAuthService();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _shakeAnimation = Tween<double>(
      begin: 0.0,
      end: 11.0,
    ).chain(CurveTween(curve: Curves.elasticIn)).animate(_shakeController);

    _verifyWaveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _peekTimer?.cancel();
    _shakeController.dispose();
    _verifyWaveController.dispose();
    super.dispose();
  }

  void _onDigit(String digit) {
    if (_pin.length >= 6 || _isLoading) return;

    HapticFeedback.selectionClick();
    _peekTimer?.cancel();

    final insertedIdx = _pin.length;
    setState(() {
      _pin += digit;
      _peekIndex = _pin.length < 6 ? insertedIdx : -1;
      _errorMessage = null;
    });

    if (_pin.length == 6) {
      _handleLogin();
    } else {
      _peekTimer = Timer(const Duration(milliseconds: 220), () {
        if (!mounted) return;
        setState(() {
          _peekIndex = -1;
        });
      });
    }
  }

  void _onDelete() {
    if (_pin.isEmpty || _isLoading) return;

    HapticFeedback.selectionClick();
    _peekTimer?.cancel();

    setState(() {
      _peekIndex = -1;
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  void _onClear() {
    if (_isLoading || (_pin.isEmpty && _errorMessage == null)) return;
    HapticFeedback.lightImpact();
    _peekTimer?.cancel();
    setState(() {
      _pin = '';
      _peekIndex = -1;
      _errorMessage = null;
    });
  }

  Future<void> _handleLogin() async {
    _peekTimer?.cancel();
    setState(() {
      _isLoading = true;
      _peekIndex = -1;
      _errorMessage = null;
    });
    _verifyWaveController.repeat();

    try {
      final cleanPhone = AuthService.normalizePhone(widget.phone);
      final user = await _authService.login(phone: cleanPhone, pin: _pin);

      if (!mounted) return;
      await AuthStorage.instance.saveLastPhone(cleanPhone);
      await _biometricService.savePin(cleanPhone, _pin);
      await AuthStorage.instance.setSeenSplash(true);
      if (!mounted) return;

      _verifyWaveController.stop();
      HapticFeedback.mediumImpact();
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/home', (route) => false, arguments: user);
    } on ApiException catch (e) {
      if (!mounted) return;
      _verifyWaveController.stop();
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0.0);
      setState(() {
        _errorAttempts += 1;
        _errorMessage = e.message;
        _pin = '';
        _peekIndex = -1;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      _verifyWaveController.stop();
      HapticFeedback.heavyImpact();
      _shakeController.forward(from: 0.0);
      setState(() {
        _errorAttempts += 1;
        _errorMessage = 'Unable to connect to Acedex. Please check connection.';
        _pin = '';
        _peekIndex = -1;
        _isLoading = false;
      });
    }
  }

  String _formatDisplayPhone(String raw) {
    final normalized = AuthService.normalizePhone(raw);
    if (normalized.startsWith('+251') && normalized.length == 13) {
      final code = normalized.substring(0, 4);
      final p1 = normalized.substring(4, 6);
      final p2 = normalized.substring(6, 9);
      final p3 = normalized.substring(9);
      return '$code $p1 $p2 $p3';
    }
    return raw;
  }

  void _navigateToAuth() {
    Navigator.of(context).pushReplacementNamed('/auth');
  }

  Future<void> _handleBiometricUnlock() async {
    if (_isLoading || _isScanningBiometric) return;
    HapticFeedback.selectionClick();
    _peekTimer?.cancel();

    final cleanPhone = AuthService.normalizePhone(widget.phone);
    final savedPin = await _biometricService.getSavedPin(cleanPhone);
    if (!mounted) return;

    if (savedPin == null || savedPin.length != 6) {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorMessage = 'Sign in once with your PIN to enable Touch ID';
      });
      return;
    }

    final available = await _biometricService.isBiometricAvailable();
    if (!mounted) return;

    if (!available) {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorMessage = 'Biometric unlock is unavailable on this device';
      });
      return;
    }

    setState(() {
      _isScanningBiometric = true;
      _errorMessage = null;
    });
    _verifyWaveController.repeat();

    final verified = await _biometricService.authenticate();
    if (!mounted) return;

    if (!verified) {
      _verifyWaveController.stop();
      setState(() {
        _isScanningBiometric = false;
      });
      return;
    }

    // Fill all 6 PIN digits from secure device storage and trigger login
    HapticFeedback.mediumImpact();
    setState(() {
      _pin = savedPin;
      _peekIndex = -1;
      _isScanningBiometric = false;
    });

    await _handleLogin();
  }

  void _showSwitchAccountSheet() {
    HapticFeedback.selectionClick();
    final formattedPhone = _formatDisplayPhone(widget.phone);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        final sheetBg = isDark
            ? AppColors.darkRaised
            : AppColors.lightBackground;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final line = isDark ? AppColors.darkLine : AppColors.lightLine;
        final accentFill = isDark
            ? AppColors.darkAccent
            : AppColors.lightAccent;
        final accentText = isDark
            ? AppColors.darkAccentText
            : AppColors.lightPrimary;
        final softAccent = isDark
            ? AppColors.darkAccentSoft
            : AppColors.lightAccentSoft;
        final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: line,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ACEDEX CANDIDATE ACCOUNT',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: accentText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Active Account',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AcedexBounceable(
                        onTap: () => Navigator.of(sheetCtx).pop(),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: line),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            color: subtext,
                            size: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: softAccent,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: accentText.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accentFill,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const HugeIcon(
                            icon: HugeIcons.strokeRoundedCall02,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formattedPhone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Currently selected candidate number',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: subtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: accentFill,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const HugeIcon(
                            icon: HugeIcons.strokeRoundedTick02,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AcedexBounceable(
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      _navigateToAuth();
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accentText.withValues(alpha: 0.45),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedUserSwitch,
                            color: accentText,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Use another +251 phone number',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: accentText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentFill = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final accentText = isDark
        ? AppColors.darkAccentText
        : AppColors.lightPrimary;
    final softAccent = isDark
        ? AppColors.darkAccentSoft
        : AppColors.lightAccentSoft;
    final sheetBg = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft = isDark
        ? AppColors.darkErrorSoft
        : AppColors.lightErrorSoft;

    final headerGradient = isDark
        ? const [Color(0xFF0D2619), Color(0xFF07130D)]
        : const [Color(0xFF047844), Color(0xFF024E2B)];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: headerGradient.last,
        body: Column(
          children: [
            // 1. Forest Emerald Top Header Zone
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: headerGradient,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Navigation Row: Ghost Back Pill + 3-Mode Appearance Glider
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AcedexBounceable(
                            onTap: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                _navigateToAuth();
                              }
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(
                                  alpha: isDark ? 0.07 : 0.10,
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkAccentText.withValues(
                                          alpha: 0.24,
                                        )
                                      : Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const HugeIcon(
                                icon: HugeIcons.strokeRoundedArrowLeft01,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                          const AcedexThemeToggle(
                            compact: true,
                            onDarkHeader: true,
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Headline + Electric Lime Accent Bar
                      const Text(
                        'Enter your PIN',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: 44,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: AppColors.limeHighlight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. Rounded-Top Main Content Card Sheet
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                  border: isDark ? Border(top: BorderSide(color: line)) : null,
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? const Color(0xB8000000)
                          : const Color(0x3D12272D),
                      blurRadius: 36,
                      offset: const Offset(0, -14),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              24,
                              20,
                              18,
                            ),
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                // Top Block: Account Pill Row + 6-Slot PIN Track + Status
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildAccountRow(
                                      theme: theme,
                                      surface: surface,
                                      line: line,
                                      softAccent: softAccent,
                                      accentText: accentText,
                                      subtext: subtext,
                                    ),
                                    const SizedBox(height: 24),
                                    _buildPinTrack(
                                      availableWidth: constraints.maxWidth - 40,
                                      isDark: isDark,
                                      surface: surface,
                                      softAccent: softAccent,
                                      accentFill: accentFill,
                                      accentText: accentText,
                                      line: line,
                                      errorColor: errorColor,
                                      errorSoft: errorSoft,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildStatusRow(
                                      accentText: accentText,
                                      errorColor: errorColor,
                                      errorSoft: errorSoft,
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 14),

                                // Bottom Interaction Zone: Tactile 3x4 Numeric Keypad
                                NumericKeypad(
                                  keyWidth: 92,
                                  keyHeight: 66,
                                  keyRadius: 24,
                                  rowGap: 14,
                                  horizontalPadding: 4,
                                  digitFontSize: 27,
                                  onDigit: _onDigit,
                                  onDelete: _onDelete,
                                  onClear: _onClear,
                                  bottomLeftWidget: _buildBiometricKey(
                                    accentText: accentText,
                                    softAccent: softAccent,
                                    subtext: subtext,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricKey({
    required Color accentText,
    required Color softAccent,
    required Color subtext,
  }) {
    return Semantics(
      button: true,
      label: 'Unlock with Touch ID',
      child: Tooltip(
        message: 'Touch ID Quick Unlock',
        child: AcedexBounceable(
          scaleFactor: 0.90,
          onTap: (_isLoading || _isScanningBiometric)
              ? null
              : _handleBiometricUnlock,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              splashColor: softAccent,
              highlightColor: softAccent.withValues(alpha: 0.55),
              onTap: (_isLoading || _isScanningBiometric)
                  ? null
                  : _handleBiometricUnlock,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedFingerPrint,
                    color: accentText,
                    size: 24,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Touch ID',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: subtext,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountRow({
    required ThemeData theme,
    required Color surface,
    required Color line,
    required Color softAccent,
    required Color accentText,
    required Color subtext,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: AcedexBounceable(
            onTap: _isLoading ? null : _showSwitchAccountSheet,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedCall02,
                    color: accentText,
                    size: 14,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      _formatDisplayPhone(widget.phone),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        letterSpacing: -0.1,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedArrowDown01,
                    color: subtext,
                    size: 13,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        AcedexBounceable(
          onTap: _isLoading ? null : _navigateToAuth,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: softAccent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accentText.withValues(alpha: 0.24)),
            ),
            alignment: Alignment.center,
            child: Text(
              'Switch Account',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
                color: accentText,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinTrack({
    required double availableWidth,
    required bool isDark,
    required Color surface,
    required Color softAccent,
    required Color accentFill,
    required Color accentText,
    required Color line,
    required Color errorColor,
    required Color errorSoft,
  }) {
    const gap = 8.0;
    final slotWidth = ((availableWidth - (gap * 5)) / 6).clamp(
      38.0,
      48.0,
    );
    final slotHeight = (slotWidth * 1.28).clamp(50.0, 62.0);
    final totalWidth = (slotWidth * 6) + (gap * 5);
    final step = slotWidth + gap;
    final activeIdx = _pin.length.clamp(0, 5);
    final hasError = _errorMessage != null;

    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: SizedBox(
        width: totalWidth,
        height: slotHeight + 12,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
                // Kinetic Energy Scanner Beam behind slots during verification
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: _isLoading ? 1.0 : 0.0,
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutBack,
                    scale: _isLoading ? 1.0 : 0.1,
                    child: Container(
                      width: totalWidth - 12,
                      height: 3.5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            accentText,
                            AppColors.limeHighlight,
                            accentText,
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentText.withValues(alpha: 0.65),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 6 Morphing Squircle Slots
                AnimatedBuilder(
                  animation: _verifyWaveController,
                  builder: (context, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(6, (index) {
                        final isFilled = index < _pin.length;
                        final showDigit = isFilled && _peekIndex == index;

                        double waveOffset = 0.0;
                        double waveScale = 1.0;
                        if (_isLoading) {
                          final phase =
                              ((_verifyWaveController.value * 2 * math.pi) -
                              (index * 0.65));
                          final lift = math.max(0.0, math.sin(phase));
                          waveOffset = -6.0 * lift;
                          waveScale = 1.0 + (0.06 * lift);
                        }

                        final slotBg = hasError
                            ? errorSoft
                            : isFilled
                            ? softAccent
                            : surface;
                        final slotBorderColor = hasError
                            ? errorColor
                            : isFilled
                            ? accentText.withValues(alpha: isDark ? 0.55 : 0.48)
                            : line;

                        return Padding(
                          padding: EdgeInsets.only(right: index < 5 ? gap : 0),
                          child: Transform.translate(
                            offset: Offset(0, waveOffset),
                            child: Transform.scale(
                              scale: waveScale,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: slotWidth,
                                height: slotHeight,
                                decoration: BoxDecoration(
                                  color: slotBg,
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(
                                    color: slotBorderColor,
                                    width: isFilled ? 1.6 : 1.3,
                                  ),
                                  boxShadow: _isLoading
                                      ? [
                                          BoxShadow(
                                            color: accentFill.withValues(
                                              alpha: 0.24,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ]
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: isFilled
                                    ? AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        child: showDigit
                                            ? Text(
                                                _pin[index],
                                                key: ValueKey(
                                                  'digit_${index}_${_pin[index]}',
                                                ),
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  color: accentText,
                                                ),
                                              )
                                            : Container(
                                                key: ValueKey('dot_$index'),
                                                width: 13,
                                                height: 13,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: hasError
                                                      ? errorColor
                                                      : accentText,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color:
                                                          (hasError
                                                                  ? errorColor
                                                                  : accentText)
                                                              .withValues(
                                                                alpha: 0.45,
                                                              ),
                                                      blurRadius: 10,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),

                // Spring Gliding Focus Ring
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  left: activeIdx * step,
                  top: 6,
                  width: slotWidth,
                  height: slotHeight,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: _isBusy ? 0.0 : 1.0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: hasError ? errorColor : accentText,
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (hasError ? errorColor : accentText)
                                  .withValues(alpha: isDark ? 0.22 : 0.14),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
  }

  Widget _buildStatusRow({
    required Color accentText,
    required Color errorColor,
    required Color errorSoft,
  }) {
    if (_isBusy) {
      return SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AcedexDotsLoader(color: accentText, dotSize: 5.5, gap: 3.5),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _isScanningBiometric
                    ? 'Scanning Touch ID...'
                    : 'Verifying credentials...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: accentText,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      final prefix = _errorAttempts >= 2 ? '($_errorAttempts attempts) • ' : '';
      return Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: errorSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedAlertCircle,
              color: errorColor,
              size: 14,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$prefix$_errorMessage',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: errorColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox(height: 28);
  }
}
