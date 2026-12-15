import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/profile_models.dart';

/// Focused Digital Exam Pass Card
///
/// Displays the student's exam credentials (`Candidate ID`, `Admission No.`),
/// venue & session summary, QR share trigger, and primary export action without
/// duplicating profile attributes or scattering redundant edit controls.
class CandidatePassCard extends StatefulWidget {
  final ProfileCandidateRecord record;
  final bool isExporting;
  final VoidCallback onExportCredential;
  final VoidCallback onShareQr;
  final ValueChanged<String> onShowToast;

  const CandidatePassCard({
    super.key,
    required this.record,
    required this.isExporting,
    required this.onExportCredential,
    required this.onShareQr,
    required this.onShowToast,
  });

  @override
  State<CandidatePassCard> createState() => _CandidatePassCardState();
}

class _CandidatePassCardState extends State<CandidatePassCard> {
  bool _isCopiedCandidateId = false;
  bool _isCopiedAdmission = false;
  Timer? _candidateCopyTimer;
  Timer? _admissionCopyTimer;

  @override
  void dispose() {
    _candidateCopyTimer?.cancel();
    _admissionCopyTimer?.cancel();
    super.dispose();
  }

  void _copyCandidateId() {
    _candidateCopyTimer?.cancel();
    Clipboard.setData(ClipboardData(text: widget.record.candidateId));
    setState(() => _isCopiedCandidateId = true);
    widget.onShowToast('Candidate ID copied');
    _candidateCopyTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _isCopiedCandidateId = false);
    });
  }

  void _copyAdmissionNo() {
    _admissionCopyTimer?.cancel();
    Clipboard.setData(ClipboardData(text: widget.record.admissionNo));
    setState(() => _isCopiedAdmission = true);
    widget.onShowToast('Admission Number copied');
    _admissionCopyTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _isCopiedAdmission = false);
    });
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

    final passGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.darkHeroGradient,
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.lightHeroGradient,
          );

    return Container(
      decoration: BoxDecoration(
        gradient: passGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: lineColor),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Exam Pass & Share QR trigger
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AcedexLogo(
                    size: 18,
                    color: isDark ? AppColors.darkAccentText : accentColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Exam Pass',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              AcedexBounceable(
                onTap: widget.onShareQr,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedQrCode,
                        color: theme.colorScheme.onSurface,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Share QR',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Credential Identifiers Row (Candidate ID & Admission No.)
          Row(
            children: [
              Expanded(
                child: _CopyableIdentifier(
                  label: 'Candidate ID',
                  value: widget.record.candidateId,
                  isCopied: _isCopiedCandidateId,
                  accentColor: accentColor,
                  subtextColor: subtextColor,
                  semanticsLabel: 'Copy candidate ID',
                  onTap: _copyCandidateId,
                ),
              ),
              Container(
                width: 1,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: lineColor,
              ),
              Expanded(
                child: _CopyableIdentifier(
                  label: 'Admission No.',
                  value: widget.record.admissionNo,
                  isCopied: _isCopiedAdmission,
                  accentColor: accentColor,
                  subtextColor: subtextColor,
                  semanticsLabel: 'Copy admission number',
                  onTap: _copyAdmissionNo,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: lineColor),
          const SizedBox(height: 12),

          // Venue & Window Summary (concise inline rows)
          _PassMetaRow(
            label: 'Center',
            value:
                '${widget.record.examCenter} · ${widget.record.hall} · Seat ${widget.record.seatNo}',
            subtextColor: subtextColor,
            textColor: theme.colorScheme.onSurface,
          ),
          const SizedBox(height: 6),
          _PassMetaRow(
            label: 'Window',
            value: widget.record.examWindow,
            subtextColor: subtextColor,
            textColor: theme.colorScheme.onSurface,
          ),

          const SizedBox(height: 16),

          // Single Primary CTA on the Profile screen
          AcedexBounceable(
            onTap: widget.isExporting ? null : widget.onExportCredential,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: widget.isExporting
                  ? const AcedexDotsLoader(
                      color: Colors.white,
                      dotSize: 5,
                      gap: 4,
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedDownload04,
                          color: Colors.white,
                          size: 16,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Export Credential',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyableIdentifier extends StatelessWidget {
  final String label;
  final String value;
  final bool isCopied;
  final Color accentColor;
  final Color subtextColor;
  final String semanticsLabel;
  final VoidCallback onTap;

  const _CopyableIdentifier({
    required this.label,
    required this.value,
    required this.isCopied,
    required this.accentColor,
    required this.subtextColor,
    required this.semanticsLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return AcedexBounceable(
      onTap: onTap,
      child: Semantics(
        label: semanticsLabel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: subtextColor,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 5),
                Icon(
                  isCopied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 13,
                  color: isCopied ? accentColor : subtextColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PassMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final Color subtextColor;
  final Color textColor;

  const _PassMetaRow({
    required this.label,
    required this.value,
    required this.subtextColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: subtextColor,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}
