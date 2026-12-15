import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/animations/bounceable.dart';
import '../../../../core/ui/buttons/acedex_button.dart';
import '../../models/student_registration_draft.dart';
import '../legal_document_sheet.dart';
import '../student_id_card.dart';

class StepReview extends StatefulWidget {
  final StudentRegistrationDraft draft;
  final bool isSubmitting;
  final VoidCallback onSubmit;
  final void Function(int targetStep) onEditStep;
  final VoidCallback onBack;

  const StepReview({
    super.key,
    required this.draft,
    required this.isSubmitting,
    required this.onSubmit,
    required this.onEditStep,
    required this.onBack,
  });

  @override
  State<StepReview> createState() => _StepReviewState();
}

class _StepReviewState extends State<StepReview> {
  final GlobalKey<StudentIdCardState> _cardKey = GlobalKey<StudentIdCardState>();
  bool _isBack = false;
  bool _acceptedLegal = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final softAccent =
        isDark ? AppColors.darkAccentSoft : AppColors.lightAccentSoft;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),

                      // Category Badge
                      Text(
                        'FINAL CHECK',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Main Title + Flip Pass Pill Button Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Review your details',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    color: isDark ? AppColors.darkText : AppColors.lightText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Tap any field to edit, or tap card to flip.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: subtext,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Interactive Flip Pass Button Pill
                          AcedexBounceable(
                            scaleFactor: 0.94,
                            onTap: () {
                              _cardKey.currentState?.toggleFlip();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: softAccent,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HugeIcon(
                                    icon: HugeIcons.strokeRoundedRotateRight01,
                                    color: accent,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isBack ? 'Show Front' : 'Flip Pass',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // 180° Flippable Student Candidate Pass
                      StudentIdCard(
                        key: _cardKey,
                        draft: widget.draft,
                        onEditStep: widget.onEditStep,
                        onFlipChanged: (flipped) {
                          setState(() {
                            _isBack = flipped;
                          });
                        },
                      ),

                      const SizedBox(height: 14),

                      // Helper Note with Rotate Icon (Defensively wrapped to avoid overflow)
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedRotateRight01,
                              color: subtext,
                              size: 13,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                _isBack
                                    ? 'Showing Digital Credential Back & Official QR Code'
                                    : 'Tap card to flip & view your digital credential QR',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: subtext,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Privacy & Terms Acceptance + Create Account Action Button
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Semantics(
                              label: 'Accept Terms of Service and Privacy Policy',
                              checked: _acceptedLegal,
                              child: InkWell(
                                key: const Key('signup_legal_checkbox'),
                                borderRadius: BorderRadius.circular(6),
                                onTap: widget.isSubmitting
                                    ? null
                                    : () => setState(() => _acceptedLegal = !_acceptedLegal),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: _acceptedLegal ? accent : Colors.transparent,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: _acceptedLegal ? accent : lineColor,
                                        width: 1.5,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: _acceptedLegal
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                runSpacing: 2,
                                children: [
                                  Text(
                                    'I agree to the ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: subtext,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => LegalDocumentSheet.show(
                                      context,
                                      LegalDocumentType.terms,
                                    ),
                                    child: Text(
                                      'Terms of Service',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: accent,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.underline,
                                        decorationColor: accent,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    ' and ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: subtext,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => LegalDocumentSheet.show(
                                      context,
                                      LegalDocumentType.privacy,
                                    ),
                                    child: Text(
                                      'Privacy Policy',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: accent,
                                        fontWeight: FontWeight.w700,
                                        decoration: TextDecoration.underline,
                                        decorationColor: accent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AcedexButton(
                          label: 'Create account',
                          variant: AcedexButtonVariant.primary,
                          size: AcedexButtonSize.lg,
                          isLoading: widget.isSubmitting,
                          isFullWidth: true,
                          trailingIcon: const HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            color: Colors.white,
                            size: 18,
                          ),
                          onPressed: (widget.isSubmitting || !_acceptedLegal)
                              ? null
                              : widget.onSubmit,
                        ),
                      ],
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
}
