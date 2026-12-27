import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../../study/models/study_models.dart';
import '../../study/widgets/unit_quick_notes_sheet.dart';
import '../models/ai_study_models.dart';

/// Full-screen Cross-Grade Module Detail Page (zero-glow, bounceable layout).
///
/// Displays:
/// - Clean top bar with circular back button and module code badge
/// - Summary card: title, mastery %, phase, rationale & flush 3.5px progress bar
/// - Textbooks section with shared Study-unit mastery checkmarks & Notes
/// - Mastery Checkpoint callout & sticky bottom action button
class AiModuleDetailSheet extends StatefulWidget {
  final TopicModuleItem module;
  final Future<TopicModuleItem?> Function(bool completed) onToggleMastered;
  final Future<TopicModuleItem?> Function(
    TopicReadingReference ref,
    bool completed,
  )?
  onToggleUnitMastery;

  const AiModuleDetailSheet({
    super.key,
    required this.module,
    required this.onToggleMastered,
    this.onToggleUnitMastery,
  });

  static Future<void> show(
    BuildContext context, {
    required TopicModuleItem module,
    required Future<TopicModuleItem?> Function(bool completed) onToggleMastered,
    Future<TopicModuleItem?> Function(
      TopicReadingReference ref,
      bool completed,
    )?
    onToggleUnitMastery,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AiModuleDetailSheet(
          module: module,
          onToggleMastered: onToggleMastered,
          onToggleUnitMastery: onToggleUnitMastery,
        ),
      ),
    );
  }

  @override
  State<AiModuleDetailSheet> createState() => _AiModuleDetailSheetState();
}

class _AiModuleDetailSheetState extends State<AiModuleDetailSheet> {
  late TopicModuleItem _module;
  bool _saving = false;
  String? _savingUnitCode;

  @override
  void initState() {
    super.initState();
    _module = widget.module;
  }

  Color _subjectTint(String code, bool isDark) {
    switch (code.toUpperCase().trim()) {
      case 'PHY':
        return isDark ? const Color(0xFF9E9CF8) : AppColors.lavenderPastel;
      case 'MAT':
        return isDark ? AppColors.darkInfo : AppColors.info;
      case 'CHE':
        return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
      case 'BIO':
        return isDark ? AppColors.darkSuccess : const Color(0xFF15803D);
      case 'ECO':
        return isDark ? AppColors.darkWarning : AppColors.peachPastel;
      case 'GEO':
        return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      case 'HIS':
        return isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
      case 'ENG':
        return isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D);
      default:
        return isDark ? AppColors.accentTextDark : AppColors.accentLight;
    }
  }

  Future<void> _handleMasteredTap() async {
    if (_saving) return;
    setState(() => _saving = true);
    final updated = await widget.onToggleMastered(!_module.isCompleted);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (updated != null) {
        _module = updated;
      }
    });
  }

  Future<void> _handleUnitMasteryTap(TopicReadingReference ref) async {
    final handler = widget.onToggleUnitMastery;
    if (handler == null || _saving || _savingUnitCode != null) return;
    final code = ref.unitCode.toUpperCase().trim();
    final isCurrentlyDone = ref.isUnitCompleted ||
        AuthStorage.instance.completedUnitsNotifier.value.contains(code);

    setState(() => _savingUnitCode = code);
    final updated = await handler(ref, !isCurrentlyDone);
    if (!mounted) return;
    setState(() {
      _savingUnitCode = null;
      if (updated != null) {
        _module = updated;
      } else {
        final nextRefs = _module.references
            .map(
              (r) => r.unitCode.toUpperCase().trim() == code
                  ? r.copyWith(isUnitCompleted: !isCurrentlyDone)
                  : r,
            )
            .toList();
        _module = _module.copyWith(references: nextRefs);
      }
    });
  }

  void _openQuickNotes(TopicReadingReference ref, Color accent) {
    final unit = StudyUnit(
      id: ref.unitCode,
      code: 'U${ref.unitNumber}',
      title: ref.unitTitle,
      examWeight: ref.pages,
      expanded: true,
      topics: const [],
      unitCode: ref.unitCode,
    );
    final subject = SubjectCurriculum(
      id: _module.subjectCode.toLowerCase(),
      name: _module.subjectName,
      mastery: _module.progressPercentage,
      lastTopicId: _module.moduleId,
      iconData: AiStudyPresets.iconForSubjectCode(_module.subjectCode),
      color: accent,
      units: const [],
    );

    UnitQuickNotesSheet.show(
      context,
      unit: unit,
      subject: subject,
      primaryActionLabel: 'Done Reading Notes',
      onCompleteAndUnlockAssessment: () {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText =
        isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final surface = AppColors.cardBackground(context);
    final raised = AppColors.mutedSurface(context);
    final line = AppColors.border(context);
    final textColor = AppColors.primaryText(context);
    final subtext = AppColors.secondaryText(context);
    final subjectTint = _subjectTint(_module.subjectCode, isDark);
    final progressColor = _module.isCompleted ? successColor : subjectTint;

    return Scaffold(
      backgroundColor: AppColors.appBackground(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Clean Full-Screen Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  Tooltip(
                    message: 'Back',
                    child: Semantics(
                      button: true,
                      label: 'Back',
                      child: AcedexBounceable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: line),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowLeft01,
                            color: textColor,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _module.subjectName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.35,
                        color: textColor,
                      ),
                    ),
                  ),
                  AcedexCodeBadge(
                    code: 'M${_module.moduleNumber}',
                    isCompleted: _module.isCompleted,
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Module Hero Card (Title, Mastery %, Rationale + flush 3.5px bar)
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _module.phase,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: subjectTint,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AcedexBadge(
                                      label:
                                          '${_module.progressPercentage}% Mastered',
                                      variant: _module.isCompleted
                                          ? AcedexBadgeVariant.success
                                          : AcedexBadgeVariant.neutral,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                AcedexMathText(
                                  _module.title,
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    height: 1.24,
                                    letterSpacing: -0.35,
                                    color: textColor,
                                  ),
                                ),
                                if (_module.rationale.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Divider(height: 1, thickness: 1, color: line),
                                  const SizedBox(height: 10),
                                  AcedexMathText(
                                    _module.rationale,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.45,
                                      color: subtext,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(
                            height: 3.5,
                            color: raised,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: (_module.progressPercentage / 100)
                                  .clamp(0.0, 1.0),
                              child: Container(color: progressColor),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 2. Textbooks Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Textbooks',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: textColor,
                          ),
                        ),
                        if (_module.references.isNotEmpty)
                          ValueListenableBuilder<Set<String>>(
                            valueListenable:
                                AuthStorage.instance.completedUnitsNotifier,
                            builder: (_, completedSet, _) {
                              final masteredCount =
                                  _module.references.where((r) {
                                final code = r.unitCode.toUpperCase().trim();
                                return r.isUnitCompleted ||
                                    completedSet.contains(code);
                              }).length;
                              return Text(
                                '$masteredCount/${_module.references.length} units mastered',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: masteredCount ==
                                          _module.references.length
                                      ? successColor
                                      : subtext,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_module.references.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: line),
                        ),
                        child: Text(
                          'Cross-grade ${_module.subjectName} textbook units.',
                          style: TextStyle(fontSize: 12.5, color: subtext),
                        ),
                      )
                    else
                      ValueListenableBuilder<Set<String>>(
                        valueListenable:
                            AuthStorage.instance.completedUnitsNotifier,
                        builder: (context, completedSet, _) {
                          return Column(
                            children: _module.references.map((ref) {
                              final normalizedCode =
                                  ref.unitCode.toUpperCase().trim();
                              final isUnitDone = ref.isUnitCompleted ||
                                  completedSet.contains(normalizedCode);
                              final isUnitSaving =
                                  _savingUnitCode == normalizedCode;
                              final stripe =
                                  isUnitDone ? successColor : subjectTint;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isUnitDone
                                        ? successColor.withValues(alpha: 0.45)
                                        : line,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        15.5,
                                        12,
                                        12,
                                        12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: stripe.withValues(
                                                alpha: isDark ? 0.18 : 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              'G${ref.grade}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: stripe,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 11),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                AcedexMathText(
                                                  'Unit ${ref.unitNumber}: ${ref.unitTitle}',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: textColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  isUnitDone
                                                      ? '${ref.unitCode} · ${ref.pages} · Mastered'
                                                      : '${ref.unitCode} · ${ref.pages}',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: isUnitDone
                                                        ? successColor
                                                        : subtext,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (ref.hasQuickNotes) ...[
                                            const SizedBox(width: 8),
                                            AcedexBounceable(
                                              onTap: () => _openQuickNotes(
                                                ref,
                                                accent,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: accentSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    HugeIcon(
                                                      icon: HugeIcons
                                                          .strokeRoundedBookOpen01,
                                                      color: accentText,
                                                      size: 13,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      'Notes',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: accentText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (widget.onToggleUnitMastery !=
                                              null) ...[
                                            const SizedBox(width: 8),
                                            Semantics(
                                              button: true,
                                              label: isUnitDone
                                                  ? 'Unmark ${ref.unitCode} mastered'
                                                  : 'Mark ${ref.unitCode} mastered',
                                              child: AcedexBounceable(
                                                onTap: () =>
                                                    _handleUnitMasteryTap(ref),
                                                child: Container(
                                                  width: 28,
                                                  height: 28,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: isUnitDone
                                                        ? successColor
                                                        : Colors.transparent,
                                                    border: Border.all(
                                                      color: isUnitDone
                                                          ? successColor
                                                          : subtext.withValues(
                                                              alpha: 0.7,
                                                            ),
                                                      width: 1.7,
                                                    ),
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: isUnitSaving
                                                      ? FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child:
                                                              AcedexDotsLoader(
                                                            color: isUnitDone
                                                                ? onAccent
                                                                : accent,
                                                            dotSize: 3,
                                                            gap: 1.5,
                                                          ),
                                                        )
                                                      : (isUnitDone
                                                          ? const Icon(
                                                              Icons
                                                                  .check_rounded,
                                                              size: 16,
                                                              color:
                                                                  Colors.white,
                                                            )
                                                          : null),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      width: 3.5,
                                      child: ColoredBox(color: stripe),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),

                    // 3. Mastery Checkpoint (subtle neutral callout with left emerald stripe)
                    if (_module.masteryCheckpoint.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 13, 14, 13),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      HugeIcon(
                                        icon: HugeIcons.strokeRoundedTarget01,
                                        color: accentText,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Mastery Checkpoint',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: accentText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  AcedexMathText(
                                    _module.masteryCheckpoint,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.45,
                                      color: textColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: 3.5,
                              child: ColoredBox(color: accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Sticky Bottom CTA
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: line)),
              ),
              child: SafeArea(
                top: false,
                child: AcedexButton(
                  label: _module.isCompleted
                      ? 'Module Mastered · Reopen'
                      : 'Mark Module Mastered',
                  variant: _module.isCompleted
                      ? AcedexButtonVariant.soft
                      : AcedexButtonVariant.primary,
                  size: AcedexButtonSize.lg,
                  isLoading: _saving,
                  leadingIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedTick02,
                    color: _module.isCompleted ? accentText : onAccent,
                    size: 18,
                  ),
                  onPressed: _handleMasteredTap,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
