import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/challenge_models.dart';

/// Minimalist bottom sheet for creating or editing a 30/60/90/Custom-day challenge.
class CreateChallengeSheet extends StatefulWidget {
  final StudyChallenge? initial;
  final Future<void> Function({
    required String title,
    required int totalDays,
    required bool reminderEnabled,
    required int reminderHour,
    required int reminderMinute,
    required bool silentBypassEnabled,
    required List<ChallengeTaskTemplate> dailyTasks,
  })
  onSave;

  const CreateChallengeSheet({super.key, this.initial, required this.onSave});

  static Future<void> show(
    BuildContext context, {
    StudyChallenge? initial,
    required Future<void> Function({
      required String title,
      required int totalDays,
      required bool reminderEnabled,
      required int reminderHour,
      required int reminderMinute,
      required bool silentBypassEnabled,
      required List<ChallengeTaskTemplate> dailyTasks,
    })
    onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => CreateChallengeSheet(initial: initial, onSave: onSave),
    );
  }

  @override
  State<CreateChallengeSheet> createState() => _CreateChallengeSheetState();
}

class _CreateChallengeSheetState extends State<CreateChallengeSheet> {
  static const List<int> _presets = [30, 60, 90];

  late final TextEditingController _titleCtrl;
  late final TextEditingController _customDaysCtrl;
  final TextEditingController _taskInputCtrl = TextEditingController();

  late int _selectedDays;
  bool _isCustomDays = false;
  late bool _reminderEnabled;
  late bool _silentBypass;
  late int _hour12;
  late int _minute;
  late bool _isPm;
  late List<ChallengeTaskTemplate> _tasks;
  bool _saving = false;
  ReminderReliabilityStatus _reliability = const ReminderReliabilityStatus();

  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minCtrl;
  late FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _titleCtrl = TextEditingController(text: init?.title ?? '');
    _selectedDays = init?.totalDays ?? 30;
    _isCustomDays = !_presets.contains(_selectedDays);
    _customDaysCtrl = TextEditingController(
      text: _isCustomDays ? '$_selectedDays' : '',
    );
    _reminderEnabled = init?.reminderEnabled ?? true;
    _silentBypass = init?.silentBypassEnabled ?? false;
    final h24 = init?.reminderHour ?? 19;
    _minute = init?.reminderMinute ?? 30;
    _isPm = h24 >= 12;
    _hour12 = h24 % 12 == 0 ? 12 : h24 % 12;
    _tasks = init != null ? List.from(init.dailyTasks) : [];

    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);

    _loadReliability();
  }

  Future<void> _loadReliability() async {
    final status = await DailyReminderService.instance.getReliabilityStatus();
    if (mounted) {
      setState(() => _reliability = status);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _customDaysCtrl.dispose();
    _taskInputCtrl.dispose();
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _periodCtrl.dispose();
    super.dispose();
  }

  int get _hour24 {
    if (_isPm) return _hour12 == 12 ? 12 : _hour12 + 12;
    return _hour12 == 12 ? 0 : _hour12;
  }

  void _addTask() {
    final text = _taskInputCtrl.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tasks.add(
        ChallengeTaskTemplate(
          id: 't_${DateTime.now().microsecondsSinceEpoch}',
          title: text,
        ),
      );
      _taskInputCtrl.clear();
    });
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      AcedexToast.show(
        context,
        message: 'Enter a challenge title',
        type: AcedexToastType.warning,
      );
      return;
    }

    int days = _selectedDays;
    if (_isCustomDays) {
      final parsed = int.tryParse(_customDaysCtrl.text.trim());
      if (parsed == null || parsed < 1 || parsed > 365) {
        AcedexToast.show(
          context,
          message: 'Enter days between 1 and 365',
          type: AcedexToastType.warning,
        );
        return;
      }
      days = parsed;
    }

    // Include unsaved text inside task input cleanly
    final pendingTask = _taskInputCtrl.text.trim();
    final finalTasks = [..._tasks];
    if (pendingTask.isNotEmpty) {
      finalTasks.add(
        ChallengeTaskTemplate(
          id: 't_${DateTime.now().microsecondsSinceEpoch}',
          title: pendingTask,
        ),
      );
    }

    setState(() => _saving = true);
    try {
      if (_reminderEnabled) {
        final permitted = await DailyReminderService.instance.hasPermission();
        if (!permitted) {
          await DailyReminderService.instance.requestPermission();
        }
      }
      await widget.onSave(
        title: title,
        totalDays: days,
        reminderEnabled: _reminderEnabled,
        reminderHour: _hour24,
        reminderMinute: _minute,
        silentBypassEnabled: _silentBypass,
        dailyTasks: finalTasks,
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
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
            // Drag Handle + Header
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 14, 10),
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
                      Text(
                        widget.initial == null
                            ? 'New Challenge'
                            : 'Edit Challenge',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      AcedexBounceable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: mutedBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: lineColor),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            size: 16,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: lineColor),

            // Form Body
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Title Input
                    TextField(
                      key: const Key('challenge_title_input'),
                      controller: _titleCtrl,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Challenge title (e.g. EUEE Math Grind)',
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
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: accent, width: 1.4),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Duration Selector (30 / 60 / 90 / Custom)
                    Row(
                      children: [
                        for (final p in _presets) ...[
                          Expanded(
                            child: AcedexBounceable(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _isCustomDays = false;
                                  _selectedDays = p;
                                });
                              },
                              child: Container(
                                key: Key('challenge_preset_$p'),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: (!_isCustomDays && _selectedDays == p)
                                      ? accent
                                      : mutedBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        (!_isCustomDays && _selectedDays == p)
                                        ? accent
                                        : lineColor,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${p}d',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        (!_isCustomDays && _selectedDays == p)
                                        ? Colors.white
                                        : theme.colorScheme.onSurface,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: AcedexBounceable(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _isCustomDays = true);
                            },
                            child: Container(
                              key: const Key('challenge_preset_custom'),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _isCustomDays ? accent : mutedBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _isCustomDays ? accent : lineColor,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Custom',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: _isCustomDays
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_isCustomDays) ...[
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('challenge_custom_days_input'),
                        controller: _customDaysCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration: InputDecoration(
                          hintText: 'Days (1–365)',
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
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: accent, width: 1.4),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    // Daily Checklist Builder
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('challenge_task_input'),
                            controller: _taskInputCtrl,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _addTask(),
                            decoration: InputDecoration(
                              hintText: 'Daily task (e.g. Solve 20 Qs)',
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
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: accent,
                                  width: 1.4,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AcedexBounceable(
                          onTap: _addTask,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_tasks.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (var i = 0; i < _tasks.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: mutedBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: lineColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _tasks[i].title,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _tasks.removeAt(i)),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: subtext,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],

                    const SizedBox(height: 18),
                    Divider(height: 1, color: lineColor),
                    const SizedBox(height: 14),

                    // Daily Reminder Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Reminder',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        AcedexToggle(
                          value: _reminderEnabled,
                          onChanged: (v) =>
                              setState(() => _reminderEnabled = v),
                        ),
                      ],
                    ),

                    if (_reminderEnabled) ...[
                      const SizedBox(height: 12),
                      AcedexWheelPickerBox(
                        borderRadius: 18,
                        bandHeight: 38,
                        bandColor: mutedBg,
                        backgroundColor: sheetBg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: AcedexWheelColumn(
                                width: null,
                                height: 112,
                                itemExtent: 36,
                                perspective: 0.002,
                                selectedFontSize: 18,
                                unselectedFontSize: 14,
                                enableHaptics: true,
                                controller: _hourCtrl,
                                itemCount: 12,
                                selectedIndex: _hour12 - 1,
                                labelBuilder: (i) =>
                                    (i + 1).toString().padLeft(2, '0'),
                                onChanged: (idx) =>
                                    setState(() => _hour12 = idx + 1),
                                selectedColor: theme.colorScheme.onSurface,
                                unselectedColor: subtext,
                              ),
                            ),
                            Text(
                              ':',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Expanded(
                              child: AcedexWheelColumn(
                                width: null,
                                height: 112,
                                itemExtent: 36,
                                perspective: 0.002,
                                selectedFontSize: 18,
                                unselectedFontSize: 14,
                                enableHaptics: true,
                                controller: _minCtrl,
                                itemCount: 60,
                                selectedIndex: _minute,
                                labelBuilder: (i) =>
                                    i.toString().padLeft(2, '0'),
                                onChanged: (idx) =>
                                    setState(() => _minute = idx),
                                selectedColor: theme.colorScheme.onSurface,
                                unselectedColor: subtext,
                              ),
                            ),
                            Expanded(
                              child: AcedexWheelColumn(
                                width: null,
                                height: 112,
                                itemExtent: 36,
                                perspective: 0.002,
                                selectedFontSize: 18,
                                unselectedFontSize: 14,
                                enableHaptics: true,
                                controller: _periodCtrl,
                                itemCount: 2,
                                selectedIndex: _isPm ? 1 : 0,
                                labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
                                onChanged: (idx) =>
                                    setState(() => _isPm = idx == 1),
                                selectedColor: theme.colorScheme.onSurface,
                                unselectedColor: subtext,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Silent / DND Alarm Bypass
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Alarm in Silent',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          AcedexToggle(
                            value: _silentBypass,
                            onChanged: (v) async {
                              setState(() => _silentBypass = v);
                              if (v && !_reliability.dndAccessGranted) {
                                await DailyReminderService.instance
                                    .openDndSettings();
                                await _loadReliability();
                              }
                            },
                          ),
                        ],
                      ),

                      if (!_reliability.batteryUnrestricted) ...[
                        const SizedBox(height: 10),
                        AcedexBounceable(
                          onTap: () async {
                            await DailyReminderService.instance
                                .requestBatteryUnrestricted();
                            await _loadReliability();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: mutedBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: lineColor),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Allow unrestricted battery',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  'Fix',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),

            // Sticky Primary CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              child: AcedexButton(
                key: const Key('challenge_save_button'),
                label: widget.initial == null ? 'Start Challenge' : 'Save',
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
