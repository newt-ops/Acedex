import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';

enum LegalDocumentType { privacy, terms }

/// Minimalist In-App Legal Sheet for Onboarding Sign-Up
class LegalDocumentSheet extends StatefulWidget {
  final LegalDocumentType type;

  const LegalDocumentSheet({super.key, required this.type});

  static Future<void> show(BuildContext context, LegalDocumentType type) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => LegalDocumentSheet(type: type),
    );
  }

  @override
  State<LegalDocumentSheet> createState() => _LegalDocumentSheetState();
}

class _LegalDocumentSheetState extends State<LegalDocumentSheet> {
  bool _copied = false;

  String get _title => widget.type == LegalDocumentType.privacy
      ? 'Privacy Policy'
      : 'Terms of Service';

  String get _url => widget.type == LegalDocumentType.privacy
      ? 'https://acedex.vercel.app/privacy'
      : 'https://acedex.vercel.app/terms';

  List<(String heading, String body)> get _sections =>
      widget.type == LegalDocumentType.privacy
          ? const [
              (
                'Data Collected',
                'Acedex stores your display name, normalized +251 phone number, bcrypt-hashed 6-digit PIN, grade (9–12), academic stream, gender, Candidate ID, study minutes, assessment scores, and Ace Coins ledger.',
              ),
              (
                'Security & Biometrics',
                'Your PIN is hashed server-side (10 bcrypt rounds) and never stored in plaintext. Device biometrics never leave your device hardware.',
              ),
              (
                'Public QR Verification',
                'Scanning a Candidate Pass QR opens acedex.vercel.app/verify/[id] and displays only your Candidate ID, name, grade/stream, verification status, and aggregated study stats. Phone numbers, PIN hashes, and wallet logs stay private.',
              ),
              (
                'Ads & Infrastructure',
                'Rewarded video sessions use Unity Ads and credit +10 AC only after full playback. Data is hosted via MongoDB Atlas, Render, and Vercel.',
              ),
            ]
          : const [
              (
                'Student Accounts & Access',
                'Register with an Ethiopian +251 number and keep your 6-digit PIN confidential. Accounts are intended for Grades 9–12 and EUEE preparation.',
              ),
              (
                'Ace Coins Rules',
                'You earn +25 AC welcome bonus, +10 AC per unit completion, +5 AC per completed assessment, +5 AC daily streak (+50 AC at 7 days), and +10 AC per rewarded video ad. Unlocking a 15-question unit assessment costs 15 AC once per unit. Ace Coins carry no cash value.',
              ),
              (
                'Candidate Pass Integrity',
                'Falsifying candidate credentials, tampering with QR verification links, or abusing reward sessions may lead to account suspension.',
              ),
              (
                'Support',
                'Questions or account deletion requests can be sent to support@acedex.edu.et (Tepi, Ethiopia).',
              ),
            ];

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: _url));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final sheetBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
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
                        _title,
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
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final sec in _sections) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sec.$1,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sec.$2,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: lineColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _url.replaceFirst('https://', ''),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: subtextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AcedexBounceable(
                            onTap: _copyLink,
                            child: Text(
                              _copied ? 'Copied' : 'Copy Link',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
