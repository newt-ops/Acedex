import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../models/dashboard_data.dart';

class _PlanSubject {
  final String id;
  final String name;
  final List<List<dynamic>> iconData;

  const _PlanSubject({
    required this.id,
    required this.name,
    required this.iconData,
  });
}

const List<_PlanSubject> _planSubjects = [
  _PlanSubject(
    id: 'physics',
    name: 'Physics',
    iconData: HugeIcons.strokeRoundedAtom01,
  ),
  _PlanSubject(
    id: 'mathematics',
    name: 'Mathematics',
    iconData: HugeIcons.strokeRoundedCalculate,
  ),
  _PlanSubject(
    id: 'chemistry',
    name: 'Chemistry',
    iconData: HugeIcons.strokeRoundedChemistry01,
  ),
  _PlanSubject(
    id: 'biology',
    name: 'Biology',
    iconData: HugeIcons.strokeRoundedDna,
  ),
  _PlanSubject(
    id: 'english',
    name: 'English',
    iconData: HugeIcons.strokeRoundedBook02,
  ),
  _PlanSubject(
    id: 'aptitude',
    name: 'Aptitude',
    iconData: HugeIcons.strokeRoundedIdea01,
  ),
];

/// Minimal Study Task Tracker Sheet
class AddStudyPlanSheet extends StatefulWidget {
  final ValueChanged<StudyTaskItem> onSave;

  const AddStudyPlanSheet({
    super.key,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<StudyTaskItem> onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.54),
      builder: (_) => AddStudyPlanSheet(onSave: onSave),
    );
  }

  @override
  State<AddStudyPlanSheet> createState() => _AddStudyPlanSheetState();
}

class _AddStudyPlanSheetState extends State<AddStudyPlanSheet> {
  static const List<int> _presetDurations = [30, 45, 60, 120];

  String _selectedSubjectId = 'physics';
  late final TextEditingController _topicController;
  final FocusNode _topicFocusNode = FocusNode();
  bool _isTopicFocused = false;

  int _durationMinutes = 45;
  bool _showCustomDial = false;
  late FixedExtentScrollController _hourWheelCtrl;
  late FixedExtentScrollController _minuteWheelCtrl;
  bool _isSaving = false;

  _PlanSubject get _currentSubject =>
      _planSubjects.firstWhere((s) => s.id == _selectedSubjectId);

  @override
  void initState() {
    super.initState();
    _topicController = TextEditingController();
    _hourWheelCtrl = FixedExtentScrollController(
      initialItem: _durationMinutes ~/ 60,
    );
    _minuteWheelCtrl = FixedExtentScrollController(
      initialItem: (_durationMinutes % 60) ~/ 5,
    );
    _topicFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isTopicFocused = _topicFocusNode.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    _hourWheelCtrl.dispose();
    _minuteWheelCtrl.dispose();
    _topicFocusNode.dispose();
    _topicController.dispose();
    super.dispose();
  }

  String _formatDurationText(int durationMins) {
    final hrs = durationMins ~/ 60;
    final mins = durationMins % 60;
    if (hrs > 0 && mins > 0) return '${hrs}h ${mins}m';
    if (hrs > 0) return '${hrs}h';
    return '${mins}m';
  }

  void _onSelectSubject(String id) {
    if (_selectedSubjectId == id) return;
    setState(() {
      _selectedSubjectId = id;
    });
  }

  void _applyDurationPreset(int presetMins) {
    HapticFeedback.selectionClick();
    setState(() {
      _durationMinutes = presetMins;
      _showCustomDial = false;
    });
  }

  void _toggleCustomDial() {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() {
      _showCustomDial = !_showCustomDial;
      if (_showCustomDial) {
        _hourWheelCtrl.dispose();
        _minuteWheelCtrl.dispose();
        _hourWheelCtrl = FixedExtentScrollController(
          initialItem: (_durationMinutes ~/ 60).clamp(0, 8),
        );
        _minuteWheelCtrl = FixedExtentScrollController(
          initialItem: ((_durationMinutes % 60) ~/ 5).clamp(0, 11),
        );
      }
    });
  }

  void _onWheelDurationChanged() {
    final h = _hourWheelCtrl.hasClients ? _hourWheelCtrl.selectedItem.clamp(0, 8) : 0;
    final mStep = _minuteWheelCtrl.hasClients ? _minuteWheelCtrl.selectedItem.clamp(0, 11) : 0;
    var nextTotal = h * 60 + mStep * 5;
    if (nextTotal < 5) {
      nextTotal = 5;
      if (_minuteWheelCtrl.hasClients) {
        _minuteWheelCtrl.jumpToItem(1);
      }
    }
    if (nextTotal != _durationMinutes) {
      HapticFeedback.selectionClick();
      setState(() {
        _durationMinutes = nextTotal;
      });
    }
  }

  Future<void> _handleSave() async {
    final topic = _topicController.text.trim();
    if (topic.isEmpty) {
      _topicFocusNode.requestFocus();
      return;
    }
    if (_isSaving) return;

    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;

    final durationStr = _formatDurationText(_durationMinutes);

    final newItem = StudyTaskItem(
      id: 'task-${DateTime.now().millisecondsSinceEpoch}',
      title: topic,
      subject: _currentSubject.name,
      duration: durationStr,
      completed: false,
    );

    widget.onSave(newItem);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raisedBg = isDark ? AppColors.darkRaised : Colors.white;
    final lineBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final durationMins = _durationMinutes;
    final isCustomDuration = !_presetDurations.contains(durationMins);
    final enteredTopic = _topicController.text.trim();

    final screenHeight = MediaQuery.sizeOf(context).height;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetBottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (screenHeight * 0.85 - viewInsetBottom).clamp(
            300.0,
            screenHeight,
          ),
        ),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: lineBorder)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.56 : 0.16),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 12),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: subtextColor.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Study Plan',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Tooltip(
                        message: 'Close',
                        child: Semantics(
                          button: true,
                          label: 'Close',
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
                ],
              ),
            ),

            Divider(height: 1, thickness: 1, color: lineBorder),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Subject Chips Row
                    Semantics(
                      label: 'Subject',
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: List.generate(_planSubjects.length, (i) {
                            final subj = _planSubjects[i];
                            final isSelected = subj.id == _selectedSubjectId;
                            return Padding(
                              padding: EdgeInsets.only(
                                right: i < _planSubjects.length - 1 ? 8 : 0,
                              ),
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: subj.name,
                                child: AcedexBounceable(
                                  onTap: () => _onSelectSubject(subj.id),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    height: 36,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? primaryColor
                                          : surfaceColor,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: isSelected
                                            ? primaryColor
                                            : lineBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        HugeIcon(
                                          icon: subj.iconData,
                                          color: isSelected
                                              ? Colors.white
                                              : subtextColor,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          subj.name,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? Colors.white
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 3. Topic Input + Contextual Suggestions
                    Semantics(
                      textField: true,
                      label: 'Study topic',
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _isTopicFocused ? raisedBg : surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _isTopicFocused ? primaryColor : lineBorder,
                            width: _isTopicFocused ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedEdit02,
                              color: _isTopicFocused
                                  ? primaryColor
                                  : subtextColor,
                              size: 16,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                focusNode: _topicFocusNode,
                                controller: _topicController,
                                textInputAction: TextInputAction.done,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                cursorColor: primaryColor,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                  color: theme.colorScheme.onSurface,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: false,
                                  fillColor: Colors.transparent,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  hintText: 'Topic',
                                  hintStyle: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.normal,
                                    color: subtextColor.withValues(alpha: 0.7),
                                  ),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            if (_topicController.text.isNotEmpty)
                              Tooltip(
                                message: 'Clear topic',
                                child: Semantics(
                                  button: true,
                                  label: 'Clear topic',
                                  child: AcedexBounceable(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _topicController.clear();
                                      });
                                    },
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: lineBorder,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: subtextColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    Divider(height: 1, thickness: 1, color: lineBorder),
                    const SizedBox(height: 16),

                    // 4. Custom Study Duration Selector (presets + interactive wheel dial)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedClock01,
                              color: subtextColor,
                              size: 16,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Duration',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _formatDurationText(durationMins),
                          key: const Key('selected_duration_readout'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Duration Shortcuts: 30m, 45m, 1h, 2h, Custom
                    Row(
                      children: [
                        ..._presetDurations.map((presetMins) {
                          final isSelected =
                              !_showCustomDial && durationMins == presetMins;
                          final label = _formatDurationText(presetMins);
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _buildDurationChip(
                                label: label,
                                isSelected: isSelected,
                                surfaceColor: surfaceColor,
                                lineBorder: lineBorder,
                                activeBg: primaryColor,
                                activeFg: Colors.white,
                                inactiveFg: subtextColor,
                                onTap: () => _applyDurationPreset(presetMins),
                              ),
                            ),
                          );
                        }),
                        Expanded(
                          child: _buildDurationChip(
                            label: 'Custom',
                            isSelected: _showCustomDial || isCustomDuration,
                            surfaceColor: surfaceColor,
                            lineBorder: lineBorder,
                            activeBg: primaryColor,
                            activeFg: Colors.white,
                            inactiveFg: subtextColor,
                            onTap: _toggleCustomDial,
                          ),
                        ),
                      ],
                    ),

                    // Custom Acedex Dual-Wheel Duration Dial
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: _showCustomDial
                          ? Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Container(
                                key: const Key('custom_duration_wheel_picker'),
                                height: 126,
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: lineBorder),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Highlighted center selection band
                                    Container(
                                      height: 36,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primaryColor.withValues(
                                          alpha: isDark ? 0.16 : 0.09,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _buildWheelColumn(
                                          key: const Key('duration_hours_wheel'),
                                          controller: _hourWheelCtrl,
                                          itemCount: 9,
                                          labelBuilder: (i) => '${i}h',
                                          selectedIdx: durationMins ~/ 60,
                                          primaryColor: primaryColor,
                                          textColor:
                                              theme.colorScheme.onSurface,
                                          subtextColor: subtextColor,
                                          onChanged: (_) =>
                                              _onWheelDurationChanged(),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 54,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          color: lineBorder,
                                        ),
                                        _buildWheelColumn(
                                          key: const Key(
                                            'duration_minutes_wheel',
                                          ),
                                          controller: _minuteWheelCtrl,
                                          itemCount: 12,
                                          labelBuilder: (i) =>
                                              '${(i * 5).toString().padLeft(2, '0')}m',
                                          selectedIdx: (durationMins % 60) ~/ 5,
                                          primaryColor: primaryColor,
                                          textColor:
                                              theme.colorScheme.onSurface,
                                          subtextColor: subtextColor,
                                          onChanged: (_) =>
                                              _onWheelDurationChanged(),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),

            // Sticky Bottom Primary CTA
            Builder(
              builder: (context) {
                final bottomInset = MediaQuery.paddingOf(context).bottom;
                return Container(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border(top: BorderSide(color: lineBorder)),
                  ),
                  child: AcedexBounceable(
                    onTap: _handleSave,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: enteredTopic.isEmpty ? 0.55 : 1.0,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: _isSaving
                            ? const AcedexDotsLoader(
                                color: Colors.white,
                                dotSize: 4.5,
                                gap: 3.5,
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Add to Plan',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWheelColumn({
    required Key key,
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int) labelBuilder,
    required int selectedIdx,
    required Color primaryColor,
    required Color textColor,
    required Color subtextColor,
    required ValueChanged<int> onChanged,
  }) {
    return SizedBox(
      width: 78,
      height: 112,
      child: ListWheelScrollView.useDelegate(
        key: key,
        controller: controller,
        itemExtent: 36,
        diameterRatio: 1.5,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, index) {
            final isSelected = index == selectedIdx;
            return Center(
              child: Text(
                labelBuilder(index),
                style: TextStyle(
                  fontSize: isSelected ? 16 : 13.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isSelected
                      ? primaryColor
                      : subtextColor.withValues(alpha: 0.72),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDurationChip({
    required String label,
    required bool isSelected,
    required Color surfaceColor,
    required Color lineBorder,
    required Color activeBg,
    required Color activeFg,
    required Color inactiveFg,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: AcedexBounceable(
        onTap: onTap,
        child: Container(
          height: 30,
          decoration: BoxDecoration(
            color: isSelected ? activeBg : surfaceColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: isSelected ? activeBg : lineBorder),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isSelected ? activeFg : inactiveFg,
            ),
          ),
        ),
      ),
    );
  }
}
