import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/mock_exam_models.dart';
import '../services/mock_exam_pdf_service.dart';
import '../services/mock_exam_service.dart';
import '../widgets/mock_exam_pdf_sheet.dart';
import 'mock_exam_simulator_screen.dart';

/// Track-scoped Mock Exams Hub:
/// - Level 1: 2-column subject cards (Natural/Social + Common)
/// - Level 2: Exam versions list (V1, V2, V3) with 50 AC permanent unlock,
///   Start/Resume timed simulator, and print-ready A4 PDF export.
class MockExamsHubScreen extends StatefulWidget {
  final UserProfile? user;

  const MockExamsHubScreen({super.key, this.user});

  @override
  State<MockExamsHubScreen> createState() => _MockExamsHubScreenState();
}

class _MockExamsHubScreenState extends State<MockExamsHubScreen> {
  List<MockExamSubjectGroup> _groups = [];
  MockExamSubjectGroup? _selectedGroup;
  final Set<String> _draftCodes = {};
  bool _loading = true;
  String? _unlockingCode;
  String? _startingCode;
  String? _printingCode;

  String get _stream => (widget.user?.stream ?? 'natural').toLowerCase();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    // Load cached catalog into memory without dismissing skeleton prematurely;
    // wait for live catalog + drafts + wallet sync (7s timeout) to avoid Start->Resume jumps.
    final cached = await MockExamService.instance.getCachedCatalog(_stream);
    if (cached.isNotEmpty) {
      _groups = cached;
      _syncSelectedGroup();
    }

    try {
      final live = await MockExamService.instance
          .fetchCatalog(stream: _stream)
          .timeout(const Duration(seconds: 7));
      _groups = live;
      _syncSelectedGroup();
    } catch (_) {
      // Offline fallback retains cached catalog
    }

    await Future.wait([
      _checkDrafts(_groups),
      if (EconomyService.instance.walletNotifier.value == null)
        EconomyService.instance
            .syncWalletSilent()
            .timeout(const Duration(seconds: 5), onTimeout: () {}),
    ]);

    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _syncSelectedGroup() {
    if (_selectedGroup == null) return;
    for (final g in _groups) {
      if (g.subjectCode == _selectedGroup!.subjectCode) {
        _selectedGroup = g;
        return;
      }
    }
  }

  Future<void> _checkDrafts(List<MockExamSubjectGroup> groups) async {
    final found = <String>{};
    for (final g in groups) {
      for (final e in g.exams) {
        final draft = await MockExamService.instance.loadDraft(e.examCode);
        if (draft != null) found.add(e.examCode);
      }
    }
    if (mounted) {
      setState(() {
        _draftCodes
          ..clear()
          ..addAll(found);
      });
    }
  }

  Future<void> _handleUnlock(MockExamSummary exam) async {
    final balance = EconomyService.instance.coinBalanceNotifier.value;
    if (balance < exam.unlockCostCoins) {
      await showAcedexDialog<void>(
        context,
        title: 'Need ${exam.unlockCostCoins} AC',
        message: 'Balance: $balance AC. Earn coins from units, streaks, or ads.',
        confirmLabel: 'OK',
      );
      return;
    }

    final confirmed = await showAcedexConfirmDialog(
      context,
      title: 'Unlock ${exam.subjectName} V${exam.versionNumber}?',
      message:
          'Costs ${exam.unlockCostCoins} AC once (Balance: $balance AC). Includes unlimited retakes & PDF prints.',
      confirmLabel: 'Unlock · ${exam.unlockCostCoins} AC',
      cancelLabel: 'Cancel',
      icon: Icon(
        SolarIconsBold.lockKeyhole,
        color: AppColors.primary(context),
        size: 22,
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _unlockingCode = exam.examCode);
    try {
      await MockExamService.instance.unlockExam(exam.examCode);
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: '${exam.examCode} unlocked',
        type: AcedexToastType.success,
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: 'Could not unlock right now',
        type: AcedexToastType.error,
      );
    } finally {
      if (mounted) setState(() => _unlockingCode = null);
    }
  }

  Future<void> _handleStart(MockExamSummary exam) async {
    if (_startingCode != null) return;
    setState(() => _startingCode = exam.examCode);
    try {
      final paper = await MockExamService.instance.fetchPaper(exam.examCode);
      final draft = await MockExamService.instance.loadDraft(exam.examCode);
      if (!mounted) return;
      setState(() => _startingCode = null);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MockExamSimulatorScreen(
            paper: paper,
            initialDraft: draft,
          ),
        ),
      );
      await _load();
    } catch (_) {
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: 'Connect once to download this exam',
        type: AcedexToastType.warning,
      );
    } finally {
      if (mounted && _startingCode == exam.examCode) {
        setState(() => _startingCode = null);
      }
    }
  }

  Future<void> _handlePrintPdf(MockExamSummary exam) async {
    final mode = await MockExamPdfSheet.show(
      context,
      examTitle: exam.title,
    );
    if (mode == null || !mounted) return;

    setState(() => _printingCode = exam.examCode);
    try {
      final paper = await MockExamService.instance.fetchPaper(exam.examCode);
      final ok = await MockExamPdfService.instance.printExam(paper, mode: mode);
      if (!mounted) return;
      if (!ok) {
        AcedexToast.show(
          context,
          message: 'Print service unavailable on this device',
          type: AcedexToastType.warning,
        );
      }
    } catch (_) {
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: 'Connect once to cache this exam for PDF',
        type: AcedexToastType.warning,
      );
    } finally {
      if (mounted) setState(() => _printingCode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final cardBg = AppColors.cardBackground(context);
    final lineColor = AppColors.border(context);

    return PopScope(
      canPop: _selectedGroup == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedGroup != null) {
          setState(() => _selectedGroup = null);
        }
      },
      child: AcedexAppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                color: theme.colorScheme.onSurface,
                size: 20,
              ),
              onPressed: () {
                if (_selectedGroup != null) {
                  setState(() => _selectedGroup = null);
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            title: Text(
              _selectedGroup?.subjectName ?? 'Mock Exams',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                color: theme.colorScheme.onSurface,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: ValueListenableBuilder<int>(
                  valueListenable: EconomyService.instance.coinBalanceNotifier,
                  builder: (_, balance, _) => AcedexCoinPill(
                    balance: balance,
                    onTap: () => AcedexWalletSheet.show(context),
                  ),
                ),
              ),
            ],
          ),
          body: AcedexHydrationSwitcher(
            isLoading: _loading,
            skeleton: _selectedGroup == null
                ? const AcedexMockExamsGridSkeleton()
                : const AcedexMockExamsVersionsSkeleton(),
            child: _groups.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 30,
                          ),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: lineColor),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedFile02,
                                  size: 26,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No mock exams yet',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : _selectedGroup == null
                      ? _buildSubjectsGrid(
                          theme: theme,
                          cardBg: cardBg,
                          lineColor: lineColor,
                          subtext: subtext,
                          accent: accent,
                          accentSoft: accentSoft,
                        )
                      : _buildVersionsList(
                          group: _selectedGroup!,
                          theme: theme,
                          isDark: isDark,
                          cardBg: cardBg,
                          lineColor: lineColor,
                          subtext: subtext,
                          accent: accent,
                          accentSoft: accentSoft,
                        ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectsGrid({
    required ThemeData theme,
    required Color cardBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
    required Color accentSoft,
  }) {
    final mutedBg = AppColors.mutedSurface(context);

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.12,
      ),
      itemCount: _groups.length,
      itemBuilder: (context, idx) {
        final group = _groups[idx];
        final progress = group.versionsCount == 0
            ? 0.0
            : (group.unlockedCount / group.versionsCount).clamp(0.0, 1.0);
        return AcedexBounceable(
          onTap: () => setState(() => _selectedGroup = group),
          scaleFactor: 0.96,
          child: Container(
            key: Key('mock_subject_card_${group.subjectCode}'),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: lineColor),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accentSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                group.subjectCode,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: accent,
                                ),
                              ),
                            ),
                            Text(
                              '${group.versionsCount}v',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: subtext,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.subjectName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${group.unlockedCount}/${group.versionsCount} unlocked',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: subtext,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 3.5,
                    child: ColoredBox(
                      color: mutedBg,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress,
                          heightFactor: 1.0,
                          child: ColoredBox(color: accent),
                        ),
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

  Widget _buildVersionsList({
    required MockExamSubjectGroup group,
    required ThemeData theme,
    required bool isDark,
    required Color cardBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
    required Color accentSoft,
  }) {
    final mutedBg = AppColors.mutedSurface(context);
    final accentText =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
      itemCount: group.exams.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final exam = group.exams[idx];
        final hasDraft = _draftCodes.contains(exam.examCode);
        final isUnlockingThis = _unlockingCode == exam.examCode;
        final isStartingThis = _startingCode == exam.examCode;
        final isPrinting = _printingCode == exam.examCode;
        final bestRatio = exam.attemptsCount > 0
            ? (exam.bestPercentage / 100).clamp(0.0, 1.0)
            : 0.0;

        return Container(
          key: Key('mock_exam_card_${exam.examCode}'),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lineColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 3.5,
                  child: ColoredBox(
                    color: exam.isUnlocked ? accent : lineColor,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(17, 14, 14, 17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: exam.isUnlocked ? accentSoft : mutedBg,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'V${exam.versionNumber}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: exam.isUnlocked ? accentText : subtext,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  exam.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${exam.totalQuestions} Qs · ${exam.formattedDuration}'
                                  '${exam.attemptsCount > 0 ? ' · Best ${exam.bestPercentage.round()}%' : ''}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: subtext,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      if (!exam.isUnlocked)
                        AcedexButton(
                          key: Key('mock_unlock_btn_${exam.examCode}'),
                          label: 'Locked',
                          variant: AcedexButtonVariant.surface,
                          size: AcedexButtonSize.sm,
                          leadingIcon: Icon(
                            SolarIconsBold.lockKeyhole,
                            color: subtext,
                            size: 15,
                          ),
                          isLoading: isUnlockingThis,
                          onPressed: _unlockingCode != null
                              ? null
                              : () => _handleUnlock(exam),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: AcedexButton(
                                key: Key('mock_start_btn_${exam.examCode}'),
                                label: hasDraft
                                    ? 'Resume'
                                    : (exam.attemptsCount > 0
                                        ? 'Retake'
                                        : 'Start'),
                                size: AcedexButtonSize.sm,
                                isLoading: isStartingThis,
                                onPressed: _startingCode != null
                                    ? null
                                    : () => _handleStart(exam),
                              ),
                            ),
                            const SizedBox(width: 10),
                            AcedexBounceable(
                              key: Key('mock_pdf_btn_${exam.examCode}'),
                              onTap: isPrinting
                                  ? null
                                  : () => _handlePrintPdf(exam),
                              child: Container(
                                height: 42,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: mutedBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: lineColor),
                                ),
                                alignment: Alignment.center,
                                child: isPrinting
                                    ? AcedexDotsLoader(
                                        color: accentText,
                                        dotSize: 3.5,
                                        gap: 2.5,
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          HugeIcon(
                                            icon:
                                                HugeIcons.strokeRoundedPrinter,
                                            color: theme.colorScheme.onSurface,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'PDF',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (exam.attemptsCount > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 3.5,
                    child: ColoredBox(
                      color: mutedBg,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: bestRatio,
                          heightFactor: 1.0,
                          child: ColoredBox(
                            color: exam.passed ? accent : AppColors.warning,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
