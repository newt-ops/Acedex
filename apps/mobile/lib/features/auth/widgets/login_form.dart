import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../services/auth_service.dart';

enum LoginPhoneDetectorState {
  idle,
  checking,
  registered,
  notRegistered,
}

class LoginForm extends StatefulWidget {
  final ValueChanged<UserProfile>? onSuccess;
  final VoidCallback onSwitchToRegister;
  final AuthService? authService;
  final String? initialPhone;
  final ValueChanged<String>? onPhoneSubmitted;

  const LoginForm({
    super.key,
    this.onSuccess,
    required this.onSwitchToRegister,
    this.authService,
    this.initialPhone,
    this.onPhoneSubmitted,
  });

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _phoneController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  late final AuthService _authService;
  Timer? _debounceTimer;
  LoginPhoneDetectorState _detectorState = LoginPhoneDetectorState.idle;
  String? _errorMessage;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();

    if (widget.initialPhone != null && widget.initialPhone!.isNotEmpty) {
      _phoneController.text = EthiopianPhoneInputFormatter.format(
        _stripLeadingCountryCode(widget.initialPhone!),
      );
    }

    _phoneController.addListener(_onInputChanged);
    _phoneFocusNode.addListener(_onFocusChanged);
    if (_phoneController.text.isNotEmpty) {
      _triggerDetector();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _phoneController.removeListener(_onInputChanged);
    _phoneController.dispose();
    _phoneFocusNode.removeListener(_onFocusChanged);
    _phoneFocusNode.dispose();
    super.dispose();
  }

  String _stripLeadingCountryCode(String phone) {
    var clean = phone.trim();
    if (clean.startsWith('+251')) {
      clean = clean.substring(4);
    } else if (clean.startsWith('251')) {
      clean = clean.substring(3);
    } else if (clean.startsWith('0')) {
      clean = clean.substring(1);
    }
    return clean;
  }

  void _onFocusChanged() {
    if (!mounted) return;
    setState(() {
      _isFocused = _phoneFocusNode.hasFocus;
    });
  }

  void _onInputChanged() {
    if (!mounted) return;
    setState(() {
      _errorMessage = null;
    });
    _triggerDetector();
  }

  void _triggerDetector() {
    _debounceTimer?.cancel();
    final raw = _phoneController.text.trim();
    if (!AuthService.isValidPhone(raw)) {
      if (_detectorState != LoginPhoneDetectorState.idle) {
        setState(() {
          _detectorState = LoginPhoneDetectorState.idle;
        });
      }
      return;
    }

    setState(() {
      _detectorState = LoginPhoneDetectorState.checking;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      final clean = AuthService.normalizePhone(raw);
      final isRegistered = await _authService.checkPhoneRegistered(clean);
      if (!mounted) return;

      setState(() {
        _detectorState = isRegistered
            ? LoginPhoneDetectorState.registered
            : LoginPhoneDetectorState.notRegistered;
      });
    });
  }

  bool get _isContinueEnabled =>
      _detectorState == LoginPhoneDetectorState.registered;

  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
    });

    final raw = _phoneController.text.trim();
    if (raw.isEmpty) {
      setState(() => _errorMessage = 'Please enter your phone number.');
      return;
    }

    final cleanPhone = AuthService.normalizePhone(raw);
    if (!AuthService.isValidPhone(cleanPhone)) {
      setState(
        () => _errorMessage =
            'Please enter a valid Ethiopian mobile number (e.g. 09... or 07...).',
      );
      return;
    }

    if (_detectorState == LoginPhoneDetectorState.checking) {
      return;
    }

    if (_detectorState != LoginPhoneDetectorState.registered) {
      setState(() => _detectorState = LoginPhoneDetectorState.checking);
      final isRegistered = await _authService.checkPhoneRegistered(cleanPhone);
      if (!mounted) return;

      if (!isRegistered) {
        setState(() => _detectorState = LoginPhoneDetectorState.notRegistered);
        return;
      } else {
        setState(() => _detectorState = LoginPhoneDetectorState.registered);
      }
    }

    if (widget.onPhoneSubmitted != null) {
      widget.onPhoneSubmitted!(cleanPhone);
    } else {
      Navigator.of(context).pushNamed(
        '/auth/pin',
        arguments: {'phone': cleanPhone},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentFill = isDark ? AppColors.darkAccent : AppColors.lightPrimary;
    final accentText = isDark
        ? AppColors.darkAccentText
        : AppColors.lightPrimary;
    final softTint = isDark
        ? AppColors.darkAccentSoft
        : AppColors.lightAccentSoft;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft = isDark
        ? AppColors.darkErrorSoft
        : AppColors.lightErrorSoft;

    final isChecking = _detectorState == LoginPhoneDetectorState.checking;
    final isRegistered = _detectorState == LoginPhoneDetectorState.registered;
    final isNotRegistered =
        _detectorState == LoginPhoneDetectorState.notRegistered;
    final showErrorState = _errorMessage != null || isNotRegistered;
    final showUnderlineSweep = (_isFocused || isRegistered) && !showErrorState;

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Form Section
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Validation Error Banner
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: errorSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: errorColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedAlertCircle,
                      size: 19,
                      color: errorColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: errorColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Clean Field Label
            Text(
              'Phone Number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.25,
                color: subtext,
              ),
            ),
            const SizedBox(height: 10),

            // Clean Underline-Accented Input Row (No Background Fill Box)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // +251 Ethiopia Prefix Chip
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(
                          color: softTint,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedCall02,
                              color: accentText,
                              size: 14.5,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '+251',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: accentText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Pure Borderless, Unfilled Phone Field with Live Spacing
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          focusNode: _phoneFocusNode,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [EthiopianPhoneInputFormatter()],
                          cursorColor: accentFill,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            filled: false,
                            fillColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            hintText: '912 345 678',
                            hintStyle: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: subtext.withValues(alpha: 0.48),
                            ),
                          ),
                          onSubmitted: (_) => _submit(),
                        ),
                      ),

                      // Quick Clear Button
                      if (_phoneController.text.isNotEmpty)
                        AcedexBounceable(
                          scaleFactor: 0.88,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _phoneController.clear();
                            _phoneFocusNode.requestFocus();
                          },
                          child: Container(
                            key: const ValueKey('clear_phone_button'),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: softTint,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedCancel01,
                              size: 13,
                              color: accentText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Animated Focus / Status Underline Track
                Stack(
                  children: [
                    Container(
                      height: 1.5,
                      color: showErrorState
                          ? errorColor.withValues(alpha: 0.8)
                          : line,
                    ),
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        widthFactor: showUnderlineSweep ? 1.0 : 0.0,
                        child: Container(
                          height: 2.2,
                          color: isDark
                              ? AppColors.darkAccentText
                              : AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Only show banner when phone number is NOT registered
            if (isNotRegistered) ...[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey('status_unregistered'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: errorSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: errorColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedAlertCircle,
                      size: 19,
                      color: errorColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'This phone number is not registered yet.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: errorColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          GestureDetector(
                            onTap: widget.onSwitchToRegister,
                            child: Text(
                              'Tap here to create an account',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentText,
                                decoration: TextDecoration.underline,
                                decorationColor: accentText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 26),

            // Primary Emerald Continue / Verifying CTA (Zero Glow)
            _ContinueCtaButton(
              label: isChecking ? 'Verifying...' : 'Continue',
              isEnabled: _isContinueEnabled,
              isLoading: isChecking,
              onPressed: _isContinueEnabled ? _submit : null,
            ),
          ],
        ),

        // Clean Bottom Account Switcher Footer
        Padding(
          padding: const EdgeInsets.only(top: 28),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 2,
            runSpacing: 4,
            children: [
              Text(
                "Don't have an account?",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: subtext,
                ),
              ),
              AcedexBounceable(
                scaleFactor: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onSwitchToRegister();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: accentText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContinueCtaButton extends StatelessWidget {
  final String label;
  final bool isEnabled;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _ContinueCtaButton({
    required this.label,
    required this.isEnabled,
    required this.isLoading,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark
        ? const [Color(0xFF0A874E), Color(0xFF046A3C)]
        : const [AppColors.emerald, AppColors.emeraldDeep];

    return Opacity(
      opacity: isEnabled || isLoading ? 1.0 : 0.44,
      child: AcedexBounceable(
        scaleFactor: 0.97,
        onTap: onPressed,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                const AcedexDotsLoader(
                  color: AppColors.onAccentLight,
                  dotSize: 5.5,
                  gap: 4,
                ),
                const SizedBox(width: 10),
              ],
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.onAccentLight,
                ),
              ),
              if (!isLoading) ...[
                const SizedBox(width: 8),
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  size: 18,
                  color: AppColors.onAccentLight,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
