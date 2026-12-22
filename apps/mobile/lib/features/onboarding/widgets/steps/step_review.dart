import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/buttons/acedex_button.dart';
import '../../../../core/ui/inputs/acedex_checkbox.dart';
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
  bool _acceptedLegal = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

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
                        'Tap any field to edit.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: subtext,
                          height: 1.35,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Locked Front-Face Candidate Pass (no flip shift)
                      StudentIdCard(
                        draft: widget.draft,
                        onEditStep: widget.onEditStep,
                        enableFlip: false,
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
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: AcedexCheckbox(
                                key: const Key('signup_legal_checkbox'),
                                value: _acceptedLegal,
                                size: 20,
                                enabled: !widget.isSubmitting,
                                semanticLabel:
                                    'Accept Terms of Service and Privacy Policy',
                                onChanged: (checked) =>
                                    setState(() => _acceptedLegal = checked),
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
