import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/branding/acedex_logo.dart';

/// SharedPreferences key tracking whether the first-open beta notice was seen.
const String kBetaNoticeSeenPrefKey = 'acedex_beta_notice_seen';

/// First-open welcome screen displayed exclusively when built with
/// `--dart-define=ACEDEX_BETA=true`.
class BetaTesterWelcomeScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const BetaTesterWelcomeScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final accentText = isDark
        ? AppColors.darkAccentText
        : AppColors.lightAccent;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: line),
                  ),
                  child: const Center(child: AcedexLogo(size: 42)),
                ),
              ),
              const SizedBox(height: 22),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedInformationCircle,
                        color: accentText,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'BETA VERSION',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Welcome, Beta Tester',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: line),
                ),
                child: Text(
                  'You are using an early beta release of Acedex. Features may change and minor bugs can happen — your feedback helps make the final release better for every student.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.5, color: subtext),
                ),
              ),
              const Spacer(flex: 3),
              ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gate widget wrapped around the app when [FeatureFlags.isBetaBuild] is true.
/// Shows [BetaTesterWelcomeScreen] once on the very first open.
class BetaTesterWelcomeGate extends StatefulWidget {
  final bool initiallySeen;
  final Widget child;

  const BetaTesterWelcomeGate({
    super.key,
    required this.initiallySeen,
    required this.child,
  });

  @override
  State<BetaTesterWelcomeGate> createState() => _BetaTesterWelcomeGateState();
}

class _BetaTesterWelcomeGateState extends State<BetaTesterWelcomeGate> {
  late bool _dismissed = widget.initiallySeen;

  Future<void> _handleContinue() async {
    setState(() => _dismissed = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kBetaNoticeSeenPrefKey, true);
    } catch (_) {
      // Non-fatal if persistence is unavailable
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return widget.child;
    return BetaTesterWelcomeScreen(onContinue: _handleContinue);
  }
}
