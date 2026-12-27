import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/challenge_models.dart';

/// Bottom sheet for checking off today's challenge day card, or viewing a past
/// (completed / missed) day strictly read-only.
class DailyCardSheet extends StatefulWidget {
  final StudyChallenge challenge;
  final int dayNumber;
  final bool isReadOnly;
  final Future<void> Function({
    required bool completed,
    required List<String> completedTaskIds,
    required String note,
    ChallengeMood? mood,
  }) onSave;

  const DailyCardSheet({
    super.key,
    required this.challenge,
    required this.dayNumber,
    this.isReadOnly = false,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required StudyChallenge challenge,
    required int dayNumber,
    bool isReadOnly = false,
    required Future<void> Function({
      required bool completed,
      required List<String> completedTaskIds,
      required String note,
      ChallengeMood? mood,
    }) onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => DailyCardSheet(
        challenge: challenge,
        dayNumber: dayNumber,
        isReadOnly: isReadOnly || challenge.isPastDay(dayNumber),
        onSave: onSave,
      ),
    );
  }

  @override
  State<DailyCardSheet> createState() => _DailyCardSheetState();
}

class _DailyCardSheetState extends State<DailyCardSheet> {
  late bool _completed;
  late Set<String> _checkedTaskIds;
  late final TextEditingController _noteCtrl;
  ChallengeMood? _mood;
  bool _saving = false;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  bool get _readOnly =>
      widget.isReadOnly || widget.challenge.isPastDay(widget.dayNumber);

  bool get _isMissed =>
      widget.challenge.isPastDay(widget.dayNumber) && !_completed;

  @override
  void initState() {
    super.initState();
    final entry = widget.challenge.entryForDay(widget.dayNumber);
    _completed = entry.completed;
    _checkedTaskIds = Set<String>.from(entry.completedTaskIds);
    _noteCtrl = TextEditingController(text: entry.note ?? '');
    _mood = entry.mood;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  String _formattedDate() {
    final dt = StudyChallenge.parseDateKey(
      widget.challenge.dateKeyForDay(widget.dayNumber),
    );
    return '${dt.day} ${_months[dt.month - 1]}';
  }

  void _toggleTask(String id, bool checked) {
    if (_readOnly) return;
    setState(() {
      if (checked) {
        _checkedTaskIds.add(id);
      } else {
        _checkedTaskIds.remove(id);
      }
      final allDone = widget.challenge.dailyTasks.isNotEmpty &&
          widget.challenge.dailyTasks
              .every((t) => _checkedTaskIds.contains(t.id));
      if (allDone) {
        _completed = true;
      }
    });
  }

  Future<void> _save({bool? forceCompleted}) async {
    if (_readOnly) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = true);
    try {
      final finalCompleted = forceCompleted ?? _completed;
      await widget.onSave(
        completed: finalCompleted,
        completedTaskIds: _checkedTaskIds.toList(),
        note: _noteCtrl.text.trim(),
        mood: _mood,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft =
        isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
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
            // Handle + Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 16, 12),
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
                      Row(
                        children: [
                          Text(
                            'Day ${widget.dayNumber}',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: theme.colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formattedDate(),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: subtext,
                            ),
                          ),
                        ],
                      ),
                      if (_readOnly)
                        Container(
                          key: Key(
                            _isMissed
                                ? 'daily_card_missed_badge'
                                : 'daily_card_done_badge',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4.5,
                          ),
                          decoration: BoxDecoration(
                            color: _isMissed ? errorSoft : accentSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (_isMissed ? errorColor : accent)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isMissed
                                    ? Icons.close_rounded
                                    : Icons.check_rounded,
                                size: 13,
                                color: _isMissed
                                    ? errorColor
                                    : (isDark
                                        ? AppColors.darkAccentText
                                        : accent),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isMissed ? 'Missed' : 'Done',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _isMissed
                                      ? errorColor
                                      : (isDark
                                          ? AppColors.darkAccentText
                                          : accent),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        AcedexCheckbox(
                          key: const Key('daily_card_complete_checkbox'),
                          value: _completed,
                          size: 24,
                          semanticLabel: 'Mark day complete',
                          onChanged: (v) => setState(() => _completed = v),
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
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Daily Tasks Checklist
                    if (widget.challenge.dailyTasks.isNotEmpty) ...[
                      for (final task in widget.challenge.dailyTasks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Opacity(
                            opacity: _readOnly ? 0.72 : 1.0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: mutedBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: lineColor),
                              ),
                              child: IgnorePointer(
                                ignoring: _readOnly,
                                child: AcedexCheckbox(
                                  value: _checkedTaskIds.contains(task.id),
                                  label: task.title,
                                  size: 21,
                                  onChanged: (v) => _toggleTask(task.id, v),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],

                    // Compact 3-option mood/focus selector
                    Opacity(
                      opacity: _readOnly ? 0.7 : 1.0,
                      child: Row(
                        children: [
                          for (final item in const [
                            (
                              ChallengeMood.low,
                              'Low',
                              HugeIcons.strokeRoundedTired01
                            ),
                            (
                              ChallengeMood.good,
                              'Good',
                              HugeIcons.strokeRoundedSmile
                            ),
                            (
                              ChallengeMood.sharp,
                              'Sharp',
                              HugeIcons.strokeRoundedFire
                            ),
                          ]) ...[
                            Expanded(
                              child: IgnorePointer(
                                ignoring: _readOnly,
                                child: AcedexBounceable(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _mood =
                                          _mood == item.$1 ? null : item.$1;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          _mood == item.$1 ? accent : mutedBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _mood == item.$1
                                            ? accent
                                            : lineColor,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        HugeIcon(
                                          icon: item.$3,
                                          size: 16,
                                          color: _mood == item.$1
                                              ? Colors.white
                                              : subtext,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          item.$2,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: _mood == item.$1
                                                ? Colors.white
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (item.$1 != ChallengeMood.sharp)
                              const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Short Review Note (read-only on past days)
                    TextField(
                      key: const Key('daily_card_note_input'),
                      controller: _noteCtrl,
                      readOnly: _readOnly,
                      enabled: !_readOnly || _noteCtrl.text.trim().isNotEmpty,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: _readOnly ? 'No review' : 'Daily review',
                        counterText: '',
                        filled: true,
                        fillColor: mutedBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: lineColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: lineColor),
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: lineColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: _readOnly ? lineColor : accent,
                            width: _readOnly ? 1.0 : 1.4,
                          ),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              child: _readOnly
                  ? AcedexButton(
                      key: const Key('daily_card_close_button'),
                      label: 'Close',
                      variant: AcedexButtonVariant.surface,
                      onPressed: () => Navigator.of(context).pop(),
                    )
                  : AcedexButton(
                      key: const Key('daily_card_save_button'),
                      label: _completed ? 'Save' : 'Mark Day Done',
                      isLoading: _saving,
                      onPressed: _saving
                          ? null
                          : () => _save(forceCompleted: _completed ? null : true),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
