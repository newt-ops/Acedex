import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/branding/acedex_logo.dart';
import '../../../core/ui/inputs/acedex_theme_toggle.dart';
import '../../../core/ui/layout/acedex_app_background.dart';
import '../services/auth_service.dart';
import '../widgets/login_form.dart';

/// Forest Emerald Split-Hero Login Screen & Authentication Gateway (Step 1: Phone Entry)
///
/// Pairs a Forest Emerald hero header (floating Leaf-'A' medallion + 3-mode
/// capsule theme toggle) with a curved Warm Ivory / Obsidian sheet hosting
/// the underline-accented phone authentication flow, with strictly zero glow.
class AuthScreen extends StatefulWidget {
  final String? initialPhone;
  final AuthService? authService;

  const AuthScreen({
    super.key,
    this.initialPhone,
    this.authService,
    int initialTab = 0, // preserved for backwards compatibility with tests
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  void _onAuthSuccess(UserProfile user) {
    Navigator.of(context).pushReplacementNamed('/home', arguments: user);
  }

  void _goToOnboarding() {
    Navigator.of(context).pushNamed('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final routeArgs =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final prefilledPhone =
        widget.initialPhone ?? routeArgs?['prefilledPhone'] as String?;

    final heroGradient = isDark
        ? const [Color(0xFF1F1D1B), Color(0xFF161412)]
        : const [Color(0xFF047844), Color(0xFF036D3D), Color(0xFF024325)];

    final sheetBg = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: heroGradient.last,
        body: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: heroGradient,
                ),
              ),
            ),
            // Woven diamond dot-matrix texture behind the hero header
            const Positioned.fill(
              child: AcedexDotPatternLayer(forceLightDots: true),
            ),
            Column(
              children: [
              // 1. Deep Forest Emerald Hero Header (Zero Ambient Glow Orbs)
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top Bar: Brand Wordmark + Custom Capsule Theme Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Acedex',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: AppColors.onAccentLight,
                            ),
                          ),
                          const AcedexThemeToggle(
                            style: AcedexThemeToggleStyle.capsule,
                            compact: true,
                            onDarkHeader: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Crisp Circular Ivory Brand Medallion (Zero Glow)
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.onAccentLight,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 2.0,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const AcedexLogo(
                          size: 48,
                          color: AppColors.emerald,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Welcome Title & Subtitle
                      const Text(
                        'Welcome Back',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.15,
                          color: AppColors.onAccentLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Sign in with your registered phone number',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onAccentLight.withValues(
                            alpha: 0.80,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Curved-Top Warm Ivory / Midnight Obsidian Form Sheet
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: sheetBg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                    border: isDark
                        ? const Border(
                            top: BorderSide(color: AppColors.darkLine),
                          )
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                    child: SafeArea(
                      top: false,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (constraints.maxHeight - 52).clamp(
                                  0.0,
                                  double.infinity,
                                ),
                              ),
                              child: LoginForm(
                                key: const ValueKey('login_form'),
                                initialPhone: prefilledPhone,
                                authService: widget.authService,
                                onSuccess: _onAuthSuccess,
                                onSwitchToRegister: _goToOnboarding,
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
}
