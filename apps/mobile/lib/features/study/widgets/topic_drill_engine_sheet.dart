import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../main.dart';
import '../models/study_models.dart';

/// Full-Page Interactive EUEE Unit Assessment Screen
///
/// Features:
/// - Forest Emerald header zone with theme switcher, live score counter, and
///   interactive tappable segmented question navigator
/// - Rounded-top sheet surface with question context chips, concept clue toggle,
///   bookmarking, option selection + distractor elimination (strikethrough),
///   instant EUEE rationale drawer, sticky bottom navigation dock, exit pause
///   sheet, and completion summary with review mode.
class TopicDrillEngineSheet extends StatefulWidget {
  final List<DrillQuestionItem> questions;
  final String headerBadge;
  final String headerTitle;
  final SubjectCurriculum subject;
  final Function(int score, int total, int boost) onDrillCompleted;
  final void Function(List<Map<String, dynamic>> answers, int durationSeconds)?
      onAssessmentCompletedWithAnswers;

  const TopicDrillEngineSheet({
    super.key,
    required this.questions,
    required this.headerBadge,
    required this.headerTitle,
    required this.subject,
    required this.onDrillCompleted,
    this.onAssessmentCompletedWithAnswers,
  });

  static Future<void> show(
    BuildContext context, {
    required List<DrillQuestionItem> questions,
    required String headerBadge,
    required String headerTitle,
    required SubjectCurriculum subject,
    required Function(int score, int total, int boost) onDrillCompleted,
    void Function(List<Map<String, dynamic>> answers, int durationSeconds)?
        onAssessmentCompletedWithAnswers,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => TopicDrillEngineSheet(
          questions: questions,
          headerBadge: headerBadge,
          headerTitle: headerTitle,
          subject: subject,
          onDrillCompleted: onDrillCompleted,
          onAssessmentCompletedWithAnswers: onAssessmentCompletedWithAnswers,
        ),
      ),
    );
  }

  @override
  State<TopicDrillEngineSheet> createState() => _TopicDrillEngineSheetState();
}

class _TopicDrillEngineSheetState extends State<TopicDrillEngineSheet>
    with SingleTickerProviderStateMixin {
  static const List<String> _optionLetters = ['A', 'B', 'C', 'D'];
  final DateTime _startedAt = DateTime.now();

  final Map<int, int?> _selectedByQuestion = {};
  final Set<int> _submittedQuestions = {};
  final Map<int, Set<int>> _eliminatedByQuestion = {};
  final Set<int> _bookmarkedQuestions = {};
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _wrongShakeController;
  late final Animation<double> _wrongShakeAnimation;

  int _currentIndex = 0;
  bool _showHint = false;
  bool _isCompleted = false;
  bool _callbacksDispatched = false;
  int _boost = 0;

  @override
  void initState() {
    super.initState();
    _wrongShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _wrongShakeAnimation = Tween<double>(begin: 0.0, end: 8.0)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_wrongShakeController);
  }

  @override
  void dispose() {
    _wrongShakeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _score {
    int correct = 0;
    for (final qIdx in _submittedQuestions) {
      if (qIdx >= 0 && qIdx < widget.questions.length) {
        if (_selectedByQuestion[qIdx] == widget.questions[qIdx].correctIndex) {
          correct += 1;
        }
      }
    }
    return correct;
  }

  void _toggleThemeMode() {
    HapticFeedback.selectionClick();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    AcedexApp.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void _goToQuestion(int newIndex) {
    if (newIndex < 0 || newIndex >= widget.questions.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isCompleted = false;
      _currentIndex = newIndex;
      _showHint = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _handleSelectOption(int index) {
    if (_submittedQuestions.contains(_currentIndex)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _eliminatedByQuestion[_currentIndex]?.remove(index);
      _selectedByQuestion[_currentIndex] = index;
    });
  }

  void _handleToggleEliminate(int optionIndex) {
    if (_submittedQuestions.contains(_currentIndex)) return;
    HapticFeedback.selectionClick();
    setState(() {
      final eliminated =
          _eliminatedByQuestion.putIfAbsent(_currentIndex, () => <int>{});
      if (eliminated.contains(optionIndex)) {
        eliminated.remove(optionIndex);
      } else {
        eliminated.add(optionIndex);
        if (_selectedByQuestion[_currentIndex] == optionIndex) {
          _selectedByQuestion[_currentIndex] = null;
        }
      }
    });
  }

  void _handlePrimaryAction() {
    final total = widget.questions.length;
    final isSubmitted = _submittedQuestions.contains(_currentIndex);
    final selected = _selectedByQuestion[_currentIndex];

    if (!isSubmitted) {
      if (selected == null) return;
      final isRight = selected == widget.questions[_currentIndex].correctIndex;
      if (isRight) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
        _wrongShakeController.forward(from: 0.0);
      }
      setState(() {
        _submittedQuestions.add(_currentIndex);
      });
      return;
    }

    if (_currentIndex < total - 1) {
      _goToQuestion(_currentIndex + 1);
      return;
    }

    _completeAssessment();
  }

  void _completeAssessment() {
    final total = widget.questions.length;
    final currentScore = _score;
    final boost = math.max(1, ((currentScore / total) * 3).round());

    setState(() {
      _boost = boost;
      _isCompleted = true;
    });

    if (_callbacksDispatched) return;
    _callbacksDispatched = true;

    final elapsedSec = DateTime.now().difference(_startedAt).inSeconds;
    final answers = List.generate(total, (i) {
      final chosen = _selectedByQuestion[i];
      return <String, dynamic>{
        'questionId': widget.questions[i].topicCode,
        'selectedOptionId': (chosen != null && chosen < _optionLetters.length)
            ? _optionLetters[chosen]
            : null,
      };
    });

    widget.onDrillCompleted(currentScore, total, boost);
    widget.onAssessmentCompletedWithAnswers?.call(
      answers,
      elapsedSec < 1 ? 1 : elapsedSec,
    );
  }

  void _handleCloseTap() {
    if (_isCompleted || _submittedQuestions.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    _showExitConfirmationSheet();
  }

  void _showExitConfirmationSheet() {
    HapticFeedback.selectionClick();
    final total = widget.questions.length;
    final answered = _submittedQuestions.length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final isDark = theme.brightness == Brightness.dark;
        final sheetBg =
            isDark ? AppColors.darkRaised : AppColors.lightBackground;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final line = isDark ? AppColors.darkLine : AppColors.lightLine;
        final accentFill =
            isDark ? AppColors.darkAccent : AppColors.lightAccent;
        final accentText =
            isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
        final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border(top: BorderSide(color: line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: line,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ASSESSMENT IN PROGRESS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: accentText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Exit Assessment?',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You have checked $answered of $total questions in ${widget.headerTitle}. Leaving now will close this attempt.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: subtext,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: AcedexBounceable(
                          onTap: () => Navigator.of(sheetCtx).pop(),
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: accentFill,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Keep Practicing',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AcedexBounceable(
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: line),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Leave Quiz',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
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
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raisedBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accentFill = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final accentText =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoft =
        isDark ? AppColors.darkAccentSoft : AppColors.lightAccentSoft;
    final lavenderBg =
        isDark ? AppColors.lavenderDarkSoft : AppColors.lavenderSoft;
    final peachBg = isDark ? AppColors.peachDarkSoft : AppColors.peachSoft;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final successBg =
        isDark ? AppColors.darkSuccessSoft : AppColors.successContainer;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorBg = isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft;

    final headerGradient = isDark
        ? const [Color(0xFF0D2619), Color(0xFF07130D)]
        : const [Color(0xFF047844), Color(0xFF024E2B)];

    final total = widget.questions.length;
    final currentScore = _score;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: headerGradient.last,
        body: Column(
          children: [
            // 1. Forest Emerald Header Zone
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: headerGradient,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Meta Pill Bar + Theme & Close Buttons
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: isDark ? 0.08 : 0.11,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isDark
                                            ? AppColors.darkAccentText
                                                .withValues(alpha: 0.24)
                                            : Colors.white.withValues(
                                                alpha: 0.18,
                                              ),
                                      ),
                                    ),
                                    child: Text(
                                      widget.headerBadge,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.1,
                                        color: AppColors.limeHighlight,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(
                                      alpha: isDark ? 0.08 : 0.11,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.darkAccentText
                                              .withValues(alpha: 0.24)
                                          : Colors.white.withValues(
                                              alpha: 0.18,
                                            ),
                                    ),
                                  ),
                                  child: Text(
                                    '${_currentIndex + 1} of $total',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AcedexBounceable(
                            onTap: _toggleThemeMode,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(
                                  alpha: isDark ? 0.08 : 0.11,
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkAccentText.withValues(
                                          alpha: 0.24,
                                        )
                                      : Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: isDark
                                    ? HugeIcons.strokeRoundedSun02
                                    : HugeIcons.strokeRoundedMoon02,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          AcedexBounceable(
                            onTap: _handleCloseTap,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(
                                  alpha: isDark ? 0.08 : 0.11,
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkAccentText.withValues(
                                          alpha: 0.24,
                                        )
                                      : Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const HugeIcon(
                                icon: HugeIcons.strokeRoundedCancel01,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Unit Title + Live Points Pill
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.headerTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4ADE80).withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF4ADE80),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$currentScore/$total Correct',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: Color(0xFF4ADE80),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Interactive Tappable N-Segment Progress Timeline
                      Row(
                        children: [
                          for (int i = 0; i < total; i++) ...[
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _goToQuestion(i),
                                child: SizedBox(
                                  height: 16,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 240,
                                      ),
                                      height: (!_isCompleted && i == _currentIndex)
                                          ? 6.5
                                          : 5.0,
                                      decoration: BoxDecoration(
                                        color: (!_isCompleted &&
                                                i == _currentIndex)
                                            ? AppColors.limeHighlight
                                            : _submittedQuestions.contains(i)
                                                ? (_selectedByQuestion[i] ==
                                                        widget.questions[i]
                                                            .correctIndex
                                                    ? const Color(0xFF4ADE80)
                                                    : const Color(0xFFF87171))
                                                : Colors.white.withValues(
                                                    alpha: 0.22,
                                                  ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: (!_isCompleted &&
                                                i == _currentIndex)
                                            ? [
                                                BoxShadow(
                                                  color: AppColors.limeHighlight
                                                      .withValues(alpha: 0.7),
                                                  blurRadius: 8,
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (i < total - 1) const SizedBox(width: 4),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. Rounded-Top Main Content Sheet
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                  border: isDark
                      ? Border(top: BorderSide(color: lineColor))
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? const Color(0xB8000000)
                          : const Color(0x3D12272D),
                      blurRadius: 36,
                      offset: const Offset(0, -14),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: _isCompleted
                      ? _buildCompletionView(
                          sheetBg: sheetBg,
                          cardBg: cardBg,
                          lineColor: lineColor,
                          textColor: textColor,
                          subtextColor: subtextColor,
                          accentFill: accentFill,
                          accentText: accentText,
                          accentSoft: accentSoft,
                          successColor: successColor,
                          successBg: successBg,
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  22,
                                  20,
                                  18,
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  switchInCurve: Curves.easeOutCubic,
                                  child: KeyedSubtree(
                                    key: ValueKey('q_$_currentIndex'),
                                    child: _buildQuestionView(
                                      widget.questions[_currentIndex],
                                      sheetBg: sheetBg,
                                      cardBg: cardBg,
                                      raisedBg: raisedBg,
                                      lineColor: lineColor,
                                      textColor: textColor,
                                      subtextColor: subtextColor,
                                      accentFill: accentFill,
                                      accentText: accentText,
                                      accentSoft: accentSoft,
                                      lavenderBg: lavenderBg,
                                      peachBg: peachBg,
                                      successColor: successColor,
                                      successBg: successBg,
                                      errorColor: errorColor,
                                      errorBg: errorBg,
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Sticky Bottom Action Dock
                            _buildBottomDock(
                              sheetBg: sheetBg,
                              cardBg: cardBg,
                              lineColor: lineColor,
                              textColor: textColor,
                              accentFill: accentFill,
                              total: total,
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

  Widget _buildQuestionView(
    DrillQuestionItem q, {
    required Color sheetBg,
    required Color cardBg,
    required Color raisedBg,
    required Color lineColor,
    required Color textColor,
    required Color subtextColor,
    required Color accentFill,
    required Color accentText,
    required Color accentSoft,
    required Color lavenderBg,
    required Color peachBg,
    required Color successColor,
    required Color successBg,
    required Color errorColor,
    required Color errorBg,
    required bool isDark,
  }) {
    final isSubmitted = _submittedQuestions.contains(_currentIndex);
    final selected = _selectedByQuestion[_currentIndex];
    final eliminated = _eliminatedByQuestion[_currentIndex] ?? const <int>{};
    final isBookmarked = _bookmarkedQuestions.contains(_currentIndex);
    final isRight = selected == q.correctIndex;
    final hasClue =
        (q.sourceReference != null && q.sourceReference!.trim().isNotEmpty) ||
            q.explanation.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Context Sub-Row (Topic Chip, Difficulty Chip, Hint, Bookmark)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: lavenderBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      q.topicTitle ?? q.topicCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: lineColor),
                    ),
                    child: Text(
                      q.difficulty,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: subtextColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (hasClue)
              AcedexBounceable(
                onTap: () => setState(() => _showHint = !_showHint),
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: peachBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedBulb,
                        color: textColor,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Hint',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(width: 6),
            AcedexBounceable(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isBookmarked) {
                    _bookmarkedQuestions.remove(_currentIndex);
                  } else {
                    _bookmarkedQuestions.add(_currentIndex);
                  }
                });
              },
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isBookmarked ? accentSoft : cardBg,
                  border: Border.all(
                    color: isBookmarked ? accentText : lineColor,
                  ),
                ),
                alignment: Alignment.center,
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedBookmark02,
                  color: isBookmarked ? accentText : subtextColor,
                  size: 14,
                ),
              ),
            ),
          ],
        ),

        // 2. Collapsible Concept Clue Banner
        if (_showHint && hasClue) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: peachBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentText.withValues(alpha: 0.16)),
            ),
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: textColor,
                ),
                children: [
                  const TextSpan(
                    text: 'Concept Clue: ',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(
                    text: (q.sourceReference != null &&
                            q.sourceReference!.trim().isNotEmpty)
                        ? '${q.sourceReference} — Focus on core principles matching ${q.topicCode}.'
                        : 'Eliminate options contradicting conservation or fundamental units for ${q.topicCode}.',
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 14),

        // 3. Question Stem
        Text(
          q.q,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: textColor,
            height: 1.42,
            letterSpacing: -0.2,
          ),
        ),

        const SizedBox(height: 7),

        Text(
          'Tap an option to select • Tap eye icon to cross out distractors',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: subtextColor,
          ),
        ),

        const SizedBox(height: 16),

        // 4. Interactive Option Cards (A-D)
        for (int i = 0; i < q.options.length; i++) ...[
          _buildOptionCard(
            q.options[i],
            letter: _optionLetters[i % _optionLetters.length],
            index: i,
            correctIndex: q.correctIndex,
            isSelected: selected == i,
            isSubmitted: isSubmitted,
            isEliminated: eliminated.contains(i) && !isSubmitted,
            sheetBg: sheetBg,
            cardBg: cardBg,
            lineColor: lineColor,
            textColor: textColor,
            subtextColor: subtextColor,
            accentFill: accentFill,
            accentText: accentText,
            accentSoft: accentSoft,
            successColor: successColor,
            successBg: successBg,
            errorColor: errorColor,
            errorBg: errorBg,
          ),
          const SizedBox(height: 10),
        ],

        // 5. Instant EUEE Rationale Drawer
        if (isSubmitted) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: isRight ? successBg : accentSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isRight
                    ? successColor
                    : accentText.withValues(alpha: 0.32),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isRight
                            ? 'CORRECT • EUEE RATIONALE'
                            : 'ANSWER: ${_optionLetters[q.correctIndex]} • EUEE RATIONALE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: isRight ? successColor : accentText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: raisedBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        q.topicCode,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: accentText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  q.explanation,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.48,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildOptionCard(
    String optionText, {
    required String letter,
    required int index,
    required int correctIndex,
    required bool isSelected,
    required bool isSubmitted,
    required bool isEliminated,
    required Color sheetBg,
    required Color cardBg,
    required Color lineColor,
    required Color textColor,
    required Color subtextColor,
    required Color accentFill,
    required Color accentText,
    required Color accentSoft,
    required Color successColor,
    required Color successBg,
    required Color errorColor,
    required Color errorBg,
  }) {
    final isCorrectOption = index == correctIndex;
    final isWrongSelected = isSubmitted && isSelected && !isCorrectOption;
    final isRightShown = isSubmitted && isCorrectOption;

    Color bg = cardBg;
    Color border = lineColor;
    double borderWidth = 1.4;
    Color badgeBg = accentSoft;
    Color badgeFg = accentText;

    if (isSubmitted) {
      if (isRightShown) {
        bg = successBg;
        border = successColor;
        borderWidth = 1.7;
        badgeBg = successColor;
        badgeFg = Colors.white;
      } else if (isWrongSelected) {
        bg = errorBg;
        border = errorColor;
        borderWidth = 1.7;
        badgeBg = errorColor;
        badgeFg = Colors.white;
      }
    } else if (isSelected) {
      bg = accentSoft;
      border = accentText;
      borderWidth = 1.7;
      badgeBg = accentFill;
      badgeFg = Colors.white;
    } else if (isEliminated) {
      bg = sheetBg;
    }

    Widget cardBody = AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isEliminated ? 0.44 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: borderWidth),
          boxShadow: isSelected && !isSubmitted
              ? [
                  BoxShadow(
                    color: accentFill.withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : isRightShown
                  ? [
                      BoxShadow(
                        color: successColor.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: isRightShown
                  ? HugeIcon(
                      icon: HugeIcons.strokeRoundedTick02,
                      color: badgeFg,
                      size: 18,
                    )
                  : isWrongSelected
                      ? HugeIcon(
                          icon: HugeIcons.strokeRoundedCancel01,
                          color: badgeFg,
                          size: 16,
                        )
                      : Text(
                          letter,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$letter. $optionText',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: textColor,
                  decoration: isEliminated
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: subtextColor,
                  decorationThickness: 1.6,
                ),
              ),
            ),
            if (!isSubmitted) ...[
              const SizedBox(width: 6),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _handleToggleEliminate(index),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isEliminated ? accentSoft : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedViewOffSlash,
                    color: isEliminated ? accentText : subtextColor,
                    size: 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (isWrongSelected) {
      cardBody = AnimatedBuilder(
        animation: _wrongShakeAnimation,
        builder: (context, child) => Transform.translate(
          offset: Offset(_wrongShakeAnimation.value, 0),
          child: child,
        ),
        child: cardBody,
      );
    }

    return AcedexBounceable(
      onTap: isSubmitted ? null : () => _handleSelectOption(index),
      child: cardBody,
    );
  }

  Widget _buildBottomDock({
    required Color sheetBg,
    required Color cardBg,
    required Color lineColor,
    required Color textColor,
    required Color accentFill,
    required int total,
  }) {
    final isSubmitted = _submittedQuestions.contains(_currentIndex);
    final hasSelection = _selectedByQuestion[_currentIndex] != null;
    final isEnabled = isSubmitted || hasSelection;

    final String primaryText;
    if (!isSubmitted) {
      primaryText = hasSelection ? 'Check Answer' : 'Select an Answer';
    } else if (_currentIndex < total - 1) {
      primaryText = 'Next Question';
    } else {
      primaryText = 'Complete Assessment';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: sheetBg,
        border: Border(top: BorderSide(color: lineColor)),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: _currentIndex > 0 ? 1.0 : 0.4,
            child: AcedexBounceable(
              onTap: _currentIndex > 0
                  ? () => _goToQuestion(_currentIndex - 1)
                  : null,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardBg,
                  border: Border.all(color: lineColor),
                ),
                alignment: Alignment.center,
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowLeft01,
                  color: textColor,
                  size: 19,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Opacity(
              opacity: isEnabled ? 1.0 : 0.42,
              child: AcedexBounceable(
                onTap: isEnabled ? _handlePrimaryAction : null,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentFill,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: isEnabled
                        ? [
                            BoxShadow(
                              color: accentFill.withValues(alpha: 0.28),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          primaryText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (isSubmitted) ...[
                        const SizedBox(width: 6),
                        const HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowRight01,
                          color: Colors.white,
                          size: 16,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionView({
    required Color sheetBg,
    required Color cardBg,
    required Color lineColor,
    required Color textColor,
    required Color subtextColor,
    required Color accentFill,
    required Color accentText,
    required Color accentSoft,
    required Color successColor,
    required Color successBg,
  }) {
    final total = widget.questions.length;
    final currentScore = _score;
    final pct = total > 0 ? ((currentScore / total) * 100).round() : 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: successBg,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedAward01,
                          color: successColor,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'ASSESSMENT COMPLETE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: accentText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$currentScore / $total Correct!',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.subject.name} mastery updated to ${widget.subject.mastery}% (+$_boost%)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: subtextColor,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Score, Accuracy & Mastery Boost Bento Strip
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryStatBox(
                              value: '$currentScore / $total',
                              label: 'Correct',
                              valueColor: successColor,
                              cardBg: cardBg,
                              lineColor: lineColor,
                              subtextColor: subtextColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryStatBox(
                              value: '$pct%',
                              label: 'Accuracy',
                              valueColor: accentText,
                              cardBg: cardBg,
                              lineColor: lineColor,
                              subtextColor: subtextColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryStatBox(
                              value: '+$_boost%',
                              label: 'Mastery',
                              valueColor: textColor,
                              cardBg: cardBg,
                              lineColor: lineColor,
                              subtextColor: subtextColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AcedexBounceable(
                        onTap: () => _goToQuestion(0),
                        child: Container(
                          height: 46,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: accentSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: accentText.withValues(alpha: 0.25),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Review All $total Questions',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: accentText,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      AcedexBounceable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          height: 48,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: accentFill,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: accentFill.withValues(alpha: 0.30),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Back to Study Syllabus',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _SummaryStatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;
  final Color cardBg;
  final Color lineColor;
  final Color subtextColor;

  const _SummaryStatBox({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.cardBg,
    required this.lineColor,
    required this.subtextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lineColor),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: subtextColor,
            ),
          ),
        ],
      ),
    );
  }
}
