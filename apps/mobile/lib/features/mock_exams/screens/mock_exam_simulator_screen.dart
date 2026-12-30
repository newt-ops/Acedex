import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/mock_exam_models.dart';
import '../services/mock_exam_service.dart';
import 'mock_exam_review_screen.dart';

/// Full-screen distraction-free timed EUEE Mock Exam Simulator:
/// - Live countdown timer (turns red under 5 minutes, auto-submits at 00:00)
/// - Flag-for-review toggle & color-coded Question Navigator sheet
/// - Collapsible shared reading passages for English/SAT/Geography
/// - Crash-safe local draft auto-save (pause/resume)
class MockExamSimulatorScreen extends StatefulWidget {
  final MockExamPaper paper;
  final MockExamDraft? initialDraft;

  const MockExamSimulatorScreen({
    super.key,
    required this.paper,
    this.initialDraft,
  });

  @override
  State<MockExamSimulatorScreen> createState() =>
      _MockExamSimulatorScreenState();
}

class _MockExamSimulatorScreenState extends State<MockExamSimulatorScreen> {
  late int _currentIndex;
  late int _remainingSeconds;
  late final int _totalSeconds;
  late Map<String, String> _answers;
  late Set<int> _flaggedNumbers;
  bool _passageExpanded = true;
  bool _submitting = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.paper.durationMinutes * 60;
    final d = widget.initialDraft;
    if (d != null) {
      _answers = Map<String, String>.from(d.answers);
      _flaggedNumbers = Set<int>.from(d.flaggedNumbers);
      _remainingSeconds = d.remainingSeconds.clamp(1, _totalSeconds);
      _currentIndex =
          d.currentIndex.clamp(0, (widget.paper.questions.length - 1).clamp(0, 999));
    } else {
      _answers = {};
      _flaggedNumbers = {};
      _remainingSeconds = _totalSeconds;
      _currentIndex = 0;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitting) return;
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        unawaited(_submit(isTimeout: true));
        return;
      }
      setState(() => _remainingSeconds -= 1);
      if (_remainingSeconds % 15 == 0) {
        unawaited(_persistDraft());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _persistDraft() async {
    if (_submitting) return;
    await MockExamService.instance.saveDraft(
      MockExamDraft(
        examCode: widget.paper.examCode,
        answers: _answers,
        flaggedNumbers: _flaggedNumbers,
        remainingSeconds: _remainingSeconds,
        currentIndex: _currentIndex,
      ),
    );
  }

  String _formatTimer(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:'
          '${m.toString().padLeft(2, '0')}:'
          '${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmExit() async {
    await _persistDraft();
    if (!mounted) return;
    final leave = await showAcedexConfirmDialog(
      context,
      title: 'Pause Exam?',
      message: 'Your answers and timer are saved.',
      confirmLabel: 'Pause',
      cancelLabel: 'Continue',
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmSubmit() async {
    final unanswered = widget.paper.questions.length - _answers.length;
    final flagged = _flaggedNumbers.length;
    final details = <String>[];
    if (unanswered > 0) details.add('$unanswered unanswered');
    if (flagged > 0) details.add('$flagged flagged');
    final msg = details.isEmpty
        ? 'Submit all ${widget.paper.questions.length} answers now?'
        : '${details.join(' · ')}. Submit anyway?';

    final confirmed = await showAcedexConfirmDialog(
      context,
      title: 'Submit Exam?',
      message: msg,
      confirmLabel: 'Submit',
      cancelLabel: 'Review',
    );
    if (confirmed == true && mounted) {
      await _submit(isTimeout: false);
    }
  }

  Future<void> _submit({required bool isTimeout}) async {
    if (_submitting) return;
    _timer?.cancel();
    setState(() => _submitting = true);
    final elapsed = (_totalSeconds - _remainingSeconds).clamp(0, _totalSeconds);
    try {
      final result = await MockExamService.instance.submitAttempt(
        paper: widget.paper,
        answers: _answers,
        durationSeconds: elapsed,
      );
      if (!mounted) return;
      if (isTimeout) {
        AcedexToast.show(
          context,
          message: 'Time up · Exam submitted',
          type: AcedexToastType.info,
        );
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => MockExamReviewScreen(
            paper: widget.paper,
            result: result,
            flaggedNumbers: _flaggedNumbers,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openNavigatorSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        final cardBg = AppColors.cardBackground(sheetCtx);
        final mutedBg = AppColors.mutedSurface(sheetCtx);
        final lineColor = AppColors.border(sheetCtx);
        final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
        final warn = isDark ? AppColors.darkWarning : AppColors.warning;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
          ),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: lineColor)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: lineColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_answers.length}/${widget.paper.questions.length} answered',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        '${_flaggedNumbers.length} flagged',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _flaggedNumbers.isNotEmpty
                              ? warn
                              : AppColors.secondaryText(sheetCtx),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: lineColor),
                Flexible(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: widget.paper.questions.length,
                    itemBuilder: (_, idx) {
                      final q = widget.paper.questions[idx];
                      final answered = _answers.containsKey(q.externalId);
                      final flagged = _flaggedNumbers.contains(q.number);
                      final current = idx == _currentIndex;

                      final bg = current
                          ? accent
                          : (answered ? accent.withValues(alpha: 0.14) : mutedBg);
                      final border = flagged
                          ? warn
                          : (current || answered ? accent : lineColor);
                      final fg = current
                          ? Colors.white
                          : (answered ? accent : theme.colorScheme.onSurface);

                      return AcedexBounceable(
                        onTap: () {
                          setState(() => _currentIndex = idx);
                          unawaited(_persistDraft());
                          Navigator.of(sheetCtx).pop();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: border,
                              width: flagged || current ? 1.8 : 1.0,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${q.number}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: fg,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final warn = isDark ? AppColors.darkWarning : AppColors.warning;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;

    final questions = widget.paper.questions;
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.paper.title)),
        body: const Center(child: Text('No questions')),
      );
    }

    final q = questions[_currentIndex];
    final section = widget.paper.sectionById(q.sectionId);
    final selectedOpt = _answers[q.externalId];
    final isFlagged = _flaggedNumbers.contains(q.number);
    final isLowTime = _remainingSeconds <= 300;
    final isLast = _currentIndex == questions.length - 1;
    final progress = (_currentIndex + 1) / questions.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmExit());
      },
      child: AcedexAppBackground(
        subtle: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: cardBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedCancel01,
                color: theme.colorScheme.onSurface,
                size: 19,
              ),
              onPressed: _confirmExit,
            ),
            title: Container(
              key: const Key('mock_exam_timer'),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: isLowTime
                    ? errorColor.withValues(alpha: 0.14)
                    : mutedBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isLowTime ? errorColor : lineColor,
                ),
              ),
              child: Text(
                _formatTimer(_remainingSeconds),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: isLowTime ? errorColor : theme.colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                key: const Key('mock_flag_button'),
                tooltip: 'Flag question',
                icon: Icon(
                  isFlagged ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                  color: isFlagged ? warn : subtext,
                  size: 21,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (isFlagged) {
                      _flaggedNumbers.remove(q.number);
                    } else {
                      _flaggedNumbers.add(q.number);
                    }
                  });
                  unawaited(_persistDraft());
                },
              ),
              IconButton(
                key: const Key('mock_navigator_button'),
                tooltip: 'Question navigator',
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedGridView,
                  color: theme.colorScheme.onSurface,
                  size: 19,
                ),
                onPressed: _openNavigatorSheet,
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(3.5),
              child: ColoredBox(
                color: mutedBg,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(height: 3.5, color: accent),
                  ),
                ),
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Collapsible Reading Passage / Section Context
                if (section != null &&
                    (section.passage?.trim().isNotEmpty == true ||
                        section.directions.trim().isNotEmpty)) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: lineColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          onTap: () => setState(
                            () => _passageExpanded = !_passageExpanded,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    section.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _passageExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: subtext,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_passageExpanded) ...[
                          Divider(height: 1, color: lineColor),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              section.passage?.trim().isNotEmpty == true
                                  ? section.passage!
                                  : section.directions,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.48,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Question Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: lineColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Q${q.number} / ${questions.length}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: subtext,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 10),
                      AcedexMathText(
                        q.question,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          height: 1.45,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Options A–D
                for (final opt in q.options) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: AcedexBounceable(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _answers[q.externalId] = opt.id);
                        unawaited(_persistDraft());
                      },
                      scaleFactor: 0.985,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: selectedOpt == opt.id ? accentSoft : cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selectedOpt == opt.id ? accent : lineColor,
                            width: selectedOpt == opt.id ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: selectedOpt == opt.id ? accent : mutedBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                opt.id,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: selectedOpt == opt.id
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: AcedexMathText(
                                  opt.text,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.38,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.paddingOf(context).bottom + 12,
            ),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(top: BorderSide(color: lineColor)),
            ),
            child: Row(
              children: [
                if (_currentIndex > 0) ...[
                  Expanded(
                    child: AcedexButton(
                      label: 'Prev',
                      variant: AcedexButtonVariant.surface,
                      size: AcedexButtonSize.md,
                      onPressed: () {
                        setState(() => _currentIndex -= 1);
                        unawaited(_persistDraft());
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: AcedexButton(
                    key: Key(isLast ? 'mock_submit_btn' : 'mock_next_btn'),
                    label: isLast ? 'Submit' : 'Next',
                    size: AcedexButtonSize.md,
                    isLoading: _submitting,
                    onPressed: _submitting
                        ? null
                        : () {
                            if (isLast) {
                              unawaited(_confirmSubmit());
                            } else {
                              setState(() => _currentIndex += 1);
                              unawaited(_persistDraft());
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
