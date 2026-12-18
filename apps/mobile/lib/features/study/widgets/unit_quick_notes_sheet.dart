import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/math/acedex_math_formula.dart';
import '../../../core/math/acedex_math_text.dart';
import '../../../core/math/latex_normalizer.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/offline/offline_vault_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/feedback/acedex_skeleton.dart';
import '../models/study_curriculum_data.dart';
import '../models/study_models.dart';

/// Cupertino Unit Quick Notes & Key Formulas Bottom Sheet
class UnitQuickNotesSheet extends StatefulWidget {
  final StudyUnit unit;
  final SubjectCurriculum subject;
  final VoidCallback onCompleteAndUnlockAssessment;
  final String? primaryActionLabel;

  const UnitQuickNotesSheet({
    super.key,
    required this.unit,
    required this.subject,
    required this.onCompleteAndUnlockAssessment,
    this.primaryActionLabel,
  });

  static Future<void> show(
    BuildContext context, {
    required StudyUnit unit,
    required SubjectCurriculum subject,
    required VoidCallback onCompleteAndUnlockAssessment,
    String? primaryActionLabel,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => UnitQuickNotesSheet(
        unit: unit,
        subject: subject,
        onCompleteAndUnlockAssessment: onCompleteAndUnlockAssessment,
        primaryActionLabel: primaryActionLabel,
      ),
    );
  }

  static String formatMathExpression(String raw) =>
      LatexNormalizer.toReadableFallback(raw);

  @override
  State<UnitQuickNotesSheet> createState() => _UnitQuickNotesSheetState();
}

class _UnitQuickNotesSheetState extends State<UnitQuickNotesSheet> {
  static final Map<String, UnitNotesData> _liveNotesCache = {};

  int? _copiedIndex;
  UnitNotesData? _notes;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final remoteCode = widget.unit.unitCode?.trim().toUpperCase();
    if (remoteCode == null || remoteCode.isEmpty) {
      _notes = _buildFallbackNotes();
      _isLoading = false;
    } else if (_liveNotesCache.containsKey(remoteCode)) {
      _notes = _liveNotesCache[remoteCode];
      _isLoading = false;
    } else {
      _isLoading = true;
      unawaited(_loadLiveNotes(remoteCode));
    }
  }

  UnitNotesData _buildFallbackNotes() {
    return StudyCurriculumData.getNotesForUnit(
      unitCode: widget.unit.code,
      unitTitle: widget.unit.title,
      subjectName: widget.subject.name,
      examWeight: widget.unit.examWeight,
    );
  }

  UnitNotesData? _parseNotesMap(Map<String, dynamic> data, String remoteCode) {
    final rawPoints = (data['summaryPoints'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final rawFormulas = (data['formulas'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(
          (f) => UnitFormulaData(
            label: f['label'] as String? ?? 'Key Formula',
            expr: f['expr'] as String? ?? '',
          ),
        )
        .where((f) => f.expr.isNotEmpty)
        .toList();
    final tip = (data['examTip'] as String? ?? '').trim();

    if (rawPoints.isEmpty && rawFormulas.isEmpty && tip.isEmpty) {
      return null;
    }

    final fallback = _buildFallbackNotes();
    final live = UnitNotesData(
      unitCode: data['unitCode'] as String? ?? widget.unit.code,
      unitTitle: data['unitTitle'] as String? ?? widget.unit.title,
      subjectName: widget.subject.name,
      examWeight: (data['examWeight'] as String?)?.isNotEmpty == true
          ? data['examWeight'] as String
          : widget.unit.examWeight,
      summaryPoints: rawPoints.isNotEmpty ? rawPoints : fallback.summaryPoints,
      formulas: rawFormulas,
      examTip: tip,
    );
    _liveNotesCache[remoteCode] = live;
    return live;
  }

  Future<void> _loadLiveNotes(String remoteCode) async {
    try {
      final res = await ApiClient.instance.get(
        ApiEndpoints.unitNotes(remoteCode),
        requiresAuth: false,
      );
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        final live = _parseNotesMap(data, remoteCode);
        if (live != null) {
          if (!mounted) return;
          setState(() {
            _notes = live;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (_) {
      final vaultNote =
          await OfflineVaultService.instance.getUnitNotes(remoteCode);
      if (vaultNote != null) {
        final offlineParsed = _parseNotesMap(vaultNote, remoteCode);
        if (offlineParsed != null && mounted) {
          setState(() {
            _notes = offlineParsed;
            _isLoading = false;
          });
          return;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _notes = _buildFallbackNotes();
      _isLoading = false;
    });
  }

  void _handleCopyFormula(int index, String formulaText) {
    Clipboard.setData(ClipboardData(text: formulaText));
    HapticFeedback.lightImpact();
    setState(() => _copiedIndex = index);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copiedIndex = null);
    });
  }

  String _formatUnitMetaLabel(String code, String subjectName) {
    final codeSource = code.trim().isNotEmpty
        ? code.trim()
        : widget.unit.code.trim();
    final match = RegExp(r'(\d+)$').firstMatch(codeSource);
    final unitNumber = match?.group(1);
    final cleanNum = unitNumber != null
        ? int.tryParse(unitNumber)?.toString() ?? unitNumber
        : null;
    if (cleanNum != null) {
      return '$subjectName · Unit $cleanNum';
    }
    return '$subjectName · $codeSource';
  }

  String? _formatExamWeightLabel(String rawWeight) {
    final pctMatch = RegExp(r'(\d+\s*%)').firstMatch(rawWeight);
    if (pctMatch == null) return null;
    return 'Weight: ${pctMatch.group(1)!.replaceAll(RegExp(r'\s+'), '')}';
  }

  List<String> _buildScannableSummaryPoints(List<String> rawPoints) {
    final items = <String>[];
    for (final raw in rawPoints) {
      final parts = raw.contains(';')
          ? raw.split(RegExp(r';\s+(?![^$]*\$)'))
          : <String>[raw];
      for (final part in parts) {
        final trimmed = part.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (trimmed.isEmpty) continue;
        final normalized = '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
        items.add(normalized);
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final accentColor = isDark ? AppColors.darkAccentText : primaryColor;
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineBorder = AppColors.border(context);
    final subtextColor = AppColors.secondaryText(context);

    final notes = _notes;
    final unitMetaLabel = _formatUnitMetaLabel(
      notes?.unitCode ?? widget.unit.code,
      notes?.subjectName ?? widget.subject.name,
    );
    final weightLabel = _formatExamWeightLabel(
      notes?.examWeight ?? widget.unit.examWeight,
    );
    final displayTitle = notes?.unitTitle ?? widget.unit.title;
    final summaryItems = notes != null
        ? _buildScannableSummaryPoints(notes.summaryPoints)
        : const <String>[];
    final hasTip = notes != null && notes.examTip.trim().isNotEmpty;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: lineBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.14),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Handle Bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4.5,
                decoration: BoxDecoration(
                  color: lineBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),

            // Sheet Header Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              unitMetaLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            if (weightLabel != null)
                              Text(
                                '· $weightLabel',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: subtextColor,
                                ),
                              ),
                            if (widget.unit.isCompleted)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: subtextColor,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Completed',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: subtextColor,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          displayTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: 'Close',
                    child: Semantics(
                      button: true,
                      label: 'Close quick notes',
                      child: AcedexBounceable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: lineBorder),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: subtextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: lineBorder),

            // Scrollable Content (Shimmer Skeleton while loading from server)
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: _isLoading || notes == null
                    ? _buildLoadingSkeleton(
                        surfaceColor: surfaceColor,
                        mutedBg: mutedBg,
                        lineBorder: lineBorder,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // =========================================================
                          // 1. SUMMARY
                          // =========================================================
                          Text(
                            'Summary',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                              color: subtextColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: lineBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int i = 0; i < summaryItems.length; i++) ...[
                                  if (i > 0)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Divider(height: 1, color: lineBorder),
                                    ),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(top: 6, right: 10),
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: subtextColor.withValues(alpha: 0.7),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      Expanded(
                                        child: AcedexMathText(
                                          summaryItems[i],
                                          highlightLeadingColonTerm: true,
                                          style: TextStyle(
                                            fontSize: 13,
                                            height: 1.45,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),

                          if (notes.formulas.isNotEmpty) ...[
                            const SizedBox(height: 20),

                            // =======================================================
                            // 2. FORMULAS (Unified neutral surface, subtle copy icon)
                            // =======================================================
                            Text(
                              'Formulas',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                                color: subtextColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: lineBorder),
                              ),
                              child: Column(
                                children: [
                                  for (int i = 0; i < notes.formulas.length; i++) ...[
                                    if (i > 0) Divider(height: 1, color: lineBorder),
                                    _buildFormulaRow(
                                      index: i,
                                      formula: notes.formulas[i],
                                      isCopied: _copiedIndex == i,
                                      accentColor: accentColor,
                                      subtextColor: subtextColor,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],

                          if (hasTip) ...[
                            const SizedBox(height: 18),

                            // =======================================================
                            // 3. COMPACT EXAM TIP CALLOUT
                            // =======================================================
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: mutedBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: lineBorder),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 3,
                                    height: 36,
                                    margin: const EdgeInsets.only(top: 2, right: 12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.darkWarning
                                          : AppColors.warning,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            HugeIcon(
                                              icon: HugeIcons.strokeRoundedBulb,
                                              color: subtextColor,
                                              size: 13,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Exam Tip',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: subtextColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        AcedexMathText(
                                          notes.examTip.trim(),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.4,
                                            fontWeight: FontWeight.w500,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),

            // Bottom Sticky Action CTA
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: lineBorder)),
              ),
              child: AcedexBounceable(
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onCompleteAndUnlockAssessment();
                },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.primaryActionLabel ?? 'Start Assessment',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton({
    required Color surfaceColor,
    required Color mutedBg,
    required Color lineBorder,
  }) {
    return AcedexSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AcedexSkeletonText(width: 72, height: 13),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lineBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AcedexSkeletonText(height: 13),
                SizedBox(height: 8),
                AcedexSkeletonText(width: 220, height: 13),
                SizedBox(height: 14),
                AcedexSkeletonText(height: 13),
                SizedBox(height: 8),
                AcedexSkeletonText(width: 190, height: 13),
                SizedBox(height: 14),
                AcedexSkeletonText(height: 13),
                SizedBox(height: 8),
                AcedexSkeletonText(width: 160, height: 13),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const AcedexSkeletonText(width: 72, height: 13),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lineBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AcedexSkeletonText(width: 110, height: 11),
                SizedBox(height: 6),
                AcedexSkeletonBox(width: 180, height: 22, borderRadius: 6),
                SizedBox(height: 16),
                AcedexSkeletonText(width: 120, height: 11),
                SizedBox(height: 6),
                AcedexSkeletonBox(width: 150, height: 22, borderRadius: 6),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: mutedBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lineBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AcedexSkeletonText(width: 72, height: 11),
                SizedBox(height: 8),
                AcedexSkeletonText(height: 12),
                SizedBox(height: 6),
                AcedexSkeletonText(width: 210, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaRow({
    required int index,
    required UnitFormulaData formula,
    required bool isCopied,
    required Color accentColor,
    required Color subtextColor,
  }) {
    final formattedExpr = UnitQuickNotesSheet.formatMathExpression(formula.expr);

    return Tooltip(
      message: 'Copy formula',
      child: Semantics(
        button: true,
        label: 'Copy ${formula.label}',
        child: AcedexBounceable(
          onTap: () => _handleCopyFormula(index, '${formula.label}: $formattedExpr'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formula.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: subtextColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AcedexMathFormula(
                        expr: formula.expr,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                isCopied
                    ? Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: accentColor,
                      )
                    : HugeIcon(
                        icon: HugeIcons.strokeRoundedCopy01,
                        size: 16,
                        color: subtextColor,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
