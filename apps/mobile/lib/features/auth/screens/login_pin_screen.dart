import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/layout/acedex_app_background.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../../onboarding/widgets/numeric_keypad.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';
import '../widgets/pin_code_tiles.dart';
import '../widgets/pin_iridescent_background.dart';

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

class _LoginPinScreenState extends State<LoginPinScreen> {
  late final AuthService _authService;
  late final BiometricAuthService _biometricService;
  String _pin = '';
  int _peekIndex = -1;
  Timer? _peekTimer;
  Timer? _errorClearTimer;
  bool _isLoading = false;
  bool _isScanningBiometric = false;
  bool _isVerified = false;
  bool _hasPinError = false;
  String? _biometricHint;

  bool get _isBusy => _isLoading || _isScanningBiometric || _isVerified;

  PinVisualState get _visualState {
    if (_isVerified) return PinVisualState.verified;
    if (_hasPinError) return PinVisualState.error;
    if (_isLoading || _isScanningBiometric) return PinVisualState.verifying;
    return PinVisualState.idle;
  }

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _biometricService = widget.biometricService ?? BiometricAuthService();
  }

  @override
  void dispose() {
    _peekTimer?.cancel();
    _errorClearTimer?.cancel();
    super.dispose();
  }

  void _triggerWrongPinError() {
    _errorClearTimer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _hasPinError = true;
      _peekIndex = -1;
      _isLoading = false;
    });
    _errorClearTimer = Timer(const Duration(milliseconds: 1050), () {
      if (!mounted) return;
      setState(() {
        _pin = '';
        _peekIndex = -1;
        _hasPinError = false;
      });
    });
  }

  void _onDigit(String digit) {
    if (_pin.length >= 6 || _isBusy || _hasPinError) return;

    HapticFeedback.selectionClick();
    _peekTimer?.cancel();
    _errorClearTimer?.cancel();

    final insertedIdx = _pin.length;
    setState(() {
      _pin += digit;
      _peekIndex = _pin.length < 6 ? insertedIdx : -1;
      _hasPinError = false;
      _biometricHint = null;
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
    if (_pin.isEmpty || _isBusy) return;

    HapticFeedback.selectionClick();
    _peekTimer?.cancel();

    setState(() {
      _peekIndex = -1;
      _pin = _pin.substring(0, _pin.length - 1);
      _hasPinError = false;
      _biometricHint = null;
    });
  }

  void _onClear() {
    if (_isBusy || (_pin.isEmpty && !_hasPinError && _biometricHint == null)) {
      return;
    }
    HapticFeedback.lightImpact();
    _peekTimer?.cancel();
    setState(() {
      _pin = '';
      _peekIndex = -1;
      _hasPinError = false;
      _biometricHint = null;
    });
  }

  Future<void> _handleLogin() async {
    _peekTimer?.cancel();
    _errorClearTimer?.cancel();
    setState(() {
      _isLoading = true;
      _isVerified = false;
      _peekIndex = -1;
      _hasPinError = false;
      _biometricHint = null;
    });

    try {
      final cleanPhone = AuthService.normalizePhone(widget.phone);
      final user = await _authService.login(phone: cleanPhone, pin: _pin);

      if (!mounted) return;
      await AuthStorage.instance.saveLastPhone(cleanPhone);
      await _biometricService.savePin(cleanPhone, _pin);
      await AuthStorage.instance.setSeenSplash(true);
      final needsReminderSetup =
          await AuthStorage.instance.shouldPromptDailyReminder(cleanPhone);
      if (!mounted) return;

      HapticFeedback.mediumImpact();
      setState(() {
        _isLoading = false;
        _isVerified = true;
      });
      await Future<void>.delayed(const Duration(milliseconds: 580));
      if (!mounted) return;

      if (needsReminderSetup) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/reminder-setup',
          (route) => false,
          arguments: {'user': user, 'phone': cleanPhone},
        );
      } else {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/home', (route) => false, arguments: user);
      }
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        final cleanPhone = AuthService.normalizePhone(widget.phone);
        final cachedProfile = await AuthStorage.instance.getProfile();
        final token = await AuthStorage.instance.getToken();
        final pinMatches =
            await AuthStorage.instance.verifyLocalPin(cleanPhone, _pin);
        if (pinMatches &&
            token != null &&
            token.isNotEmpty &&
            cachedProfile != null &&
            cachedProfile.phone != null &&
            AuthService.normalizePhone(cachedProfile.phone!) == cleanPhone) {
          final needsReminderSetup =
              await AuthStorage.instance.shouldPromptDailyReminder(cleanPhone);
          if (!mounted) return;
          HapticFeedback.mediumImpact();
          setState(() {
            _isLoading = false;
            _isVerified = true;
          });
          await Future<void>.delayed(const Duration(milliseconds: 520));
          if (!mounted) return;
          if (needsReminderSetup) {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/reminder-setup',
              (route) => false,
              arguments: {'user': cachedProfile, 'phone': cleanPhone},
            );
          } else {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/home',
              (route) => false,
              arguments: cachedProfile,
            );
          }
          return;
        }
      }
      if (!mounted) return;
      _triggerWrongPinError();
    } catch (_) {
      if (!mounted) return;
      _triggerWrongPinError();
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
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    _peekTimer?.cancel();

    final cleanPhone = AuthService.normalizePhone(widget.phone);
    final savedPin = await _biometricService.getSavedPin(cleanPhone);
    if (!mounted) return;

    if (savedPin == null || savedPin.length != 6) {
      HapticFeedback.heavyImpact();
      setState(() {
        _hasPinError = false;
        _biometricHint = 'Sign in once with your PIN to enable Touch ID';
      });
      return;
    }

    final available = await _biometricService.isBiometricAvailable();
    if (!mounted) return;

    if (!available) {
      HapticFeedback.heavyImpact();
      setState(() {
        _hasPinError = false;
        _biometricHint = 'Biometric unlock is unavailable on this device';
      });
      return;
    }

    setState(() {
      _isScanningBiometric = true;
      _hasPinError = false;
      _biometricHint = null;
    });

    final verified = await _biometricService.authenticate();
    if (!mounted) return;

    if (!verified) {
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
                        child: Text(
                          'Active Account',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: theme.colorScheme.onSurface,
                          ),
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
                          child: Text(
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
        ? const [Color(0xFF1F1D1B), Color(0xFF161412)]
        : const [Color(0xFF047844), Color(0xFF024E2B)];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: headerGradient.last,
        body: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: headerGradient,
                ),
              ),
            ),
            // Woven diamond dot-matrix texture behind the hero header
            const Positioned.fill(
              child: AcedexDotPatternLayer(forceLightDots: true),
            ),
            Column(
              children: [
              // 1. Forest Emerald Top Header Zone (Single continuous gradient, no seam)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Navigation Row: Ghost Back Pill only (no toggle mode button)
                      Row(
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
                                      ? AppColors.darkLine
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
                        ],
                      ),

                      const SizedBox(height: 12),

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

              // 2. Seamless Rounded-Top Sheet with zero-glow iridescent ribbon background
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: sheetBg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                    border: isDark
                        ? Border(top: BorderSide(color: line))
                        : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: PinIridescentBackground(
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
                                  22,
                                  20,
                                  24,
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Top Account Row
                                    _buildAccountRow(
                                      theme: theme,
                                      surface: surface,
                                      line: line,
                                      softAccent: softAccent,
                                      accentText: accentText,
                                      subtext: subtext,
                                    ),

                                    const SizedBox(height: 18),

                                    // Connected PIN Input + Keypad Block (Zero Middle Dead Zone)
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PinCodeTiles(
                                          pin: _pin,
                                          peekIndex: _peekIndex,
                                          visualState: _visualState,
                                          availableWidth:
                                              constraints.maxWidth - 40,
                                        ),
                                        const SizedBox(height: 10),
                                        _buildStatusRow(
                                          accentText: accentText,
                                          errorColor: errorColor,
                                          errorSoft: errorSoft,
                                        ),
                                        const SizedBox(height: 24),

                                        // Ergonomic Squircle 3x4 Numeric Keypad
                                        NumericKeypad(
                                          keyWidth: 76,
                                          keyHeight: 68,
                                          keyRadius: 22,
                                          columnGap: 16,
                                          rowGap: 14,
                                          horizontalPadding: 12,
                                          digitFontSize: 26,
                                          onDigit: _onDigit,
                                          onDelete: _onDelete,
                                          onClear: _onClear,
                                          bottomLeftWidget: _buildBiometricKey(
                                            accentText: accentText,
                                            softAccent: softAccent,
                                          ),
                                        ),
                                      ],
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
              ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBiometricKey({
    required Color accentText,
    required Color softAccent,
  }) {
    return Semantics(
      key: const Key('biometric_unlock_button'),
      button: true,
      label: 'Unlock with Touch ID',
      child: Tooltip(
        message: 'Touch ID Quick Unlock',
        child: AcedexBounceable(
          scaleFactor: 0.90,
          onTap: _isBusy ? null : _handleBiometricUnlock,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              splashColor: softAccent,
              highlightColor: softAccent.withValues(alpha: 0.55),
              onTap: _isBusy ? null : _handleBiometricUnlock,
              child: Center(
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedFingerprintPattern,
                  color: accentText,
                  size: 28,
                ),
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

  Widget _buildStatusRow({
    required Color accentText,
    required Color errorColor,
    required Color errorSoft,
  }) {
    if (_isLoading || _isScanningBiometric) {
      return SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AcedexDotsLoader(color: accentText, dotSize: 5.5, gap: 3.5),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _isScanningBiometric ? 'Scanning...' : 'Checking...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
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

    if (_hasPinError) {
      return SizedBox(
        height: 28,
        child: Center(
          child: Text(
            'Wrong PIN',
            key: const Key('pin_error_label'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: errorColor,
            ),
          ),
        ),
      );
    }

    if (_biometricHint != null) {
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
                _biometricHint!,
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
