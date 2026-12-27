import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/challenge_models.dart';

/// Full-screen 4-step onboarding wizard for creating or editing a
/// 30 / 60 / 90 / Custom-day Study Challenge.
///
/// Steps:
/// 1. Title
/// 2. Duration (30d / 60d / 90d / Custom with live finish date)
/// 3. Daily tasks checklist
/// 4. Daily reminder time + live battery / silent-DND reliability checks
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
  }) onSave;

  const CreateChallengeSheet({
    super.key,
    this.initial,
    required this.onSave,
  });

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
    }) onSave,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => CreateChallengeSheet(initial: initial, onSave: onSave),
      ),
    );
  }

  @override
  State<CreateChallengeSheet> createState() => _CreateChallengeSheetState();
}

class _CreateChallengeSheetState extends State<CreateChallengeSheet>
    with WidgetsBindingObserver {
  static const int _totalSteps = 4;
  static const List<int> _presets = [30, 60, 90];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late final PageController _pageCtrl;
  int _step = 0;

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
  bool _checkingReliability = false;
  ReminderReliabilityStatus _reliability = const ReminderReliabilityStatus();

  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minCtrl;
  late FixedExtentScrollController _periodCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageCtrl = PageController();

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

    _titleCtrl.addListener(_onInputChanged);
    _customDaysCtrl.addListener(_onInputChanged);
    _taskInputCtrl.addListener(_onInputChanged);
    _loadReliability();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadReliability();
    }
  }

  Future<void> _loadReliability() async {
    if (_checkingReliability) return;
    _checkingReliability = true;
    try {
      final status = await DailyReminderService.instance.getReliabilityStatus();
      if (mounted) {
        setState(() => _reliability = status);
      }
    } finally {
      _checkingReliability = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _titleCtrl.removeListener(_onInputChanged);
    _customDaysCtrl.removeListener(_onInputChanged);
    _taskInputCtrl.removeListener(_onInputChanged);
    _pageCtrl.dispose();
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

  int? get _effectiveDays {
    if (!_isCustomDays) return _selectedDays;
    final parsed = int.tryParse(_customDaysCtrl.text.trim());
    if (parsed == null || parsed < 1 || parsed > 365) return null;
    return parsed;
  }

  String _formattedEndDate() {
    final days = _effectiveDays;
    if (days == null) return '';
    final start = widget.initial != null
        ? StudyChallenge.parseDateKey(widget.initial!.startDateKey)
        : DateTime.now();
    final end = start.add(Duration(days: days - 1));
    return '${end.day} ${_months[end.month - 1]} ${end.year}';
  }

  String get _formattedReminderTime {
    final hh = _hour12.toString().padLeft(2, '0');
    final mm = _minute.toString().padLeft(2, '0');
    return '$hh:$mm ${_isPm ? 'PM' : 'AM'}';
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

  bool get _canAdvance {
    if (_step == 0) return _titleCtrl.text.trim().isNotEmpty;
    if (_step == 1) return _effectiveDays != null;
    return true;
  }

  void _goBack() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step -= 1);
    _pageCtrl.animateToPage(
      _step,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _goNext() {
    FocusScope.of(context).unfocus();
    if (!_canAdvance) return;
    HapticFeedback.selectionClick();

    // Auto-capture pending task text when leaving Step 3
    if (_step == 2 && _taskInputCtrl.text.trim().isNotEmpty) {
      _addTask();
    }

    if (_step < _totalSteps - 1) {
      setState(() => _step += 1);
      _pageCtrl.animateToPage(
        _step,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      if (_step == _totalSteps - 1) {
        _loadReliability();
      }
    }
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final days = _effectiveDays;
    if (title.isEmpty || days == null) return;

    FocusScope.of(context).unfocus();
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
        dailyTasks: _tasks,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _requestBatteryUnrestricted() async {
    HapticFeedback.selectionClick();
    final granted =
        await DailyReminderService.instance.requestBatteryUnrestricted();
    if (!mounted) return;
    await _loadReliability();
    if (!mounted) return;
    if (granted || _reliability.batteryUnrestricted) {
      AcedexToast.show(
        context,
        message: 'Battery unrestricted enabled',
        type: AcedexToastType.success,
      );
    }
  }

  Future<void> _requestNotifications() async {
    HapticFeedback.selectionClick();
    final granted = await DailyReminderService.instance.requestPermission();
    if (!mounted) return;
    await _loadReliability();
    if (!granted && mounted) {
      await DailyReminderService.instance.openNotificationSettings();
    }
  }

  Future<void> _toggleSilentBypass(bool value) async {
    setState(() => _silentBypass = value);
    await DailyReminderService.instance.setSilentBypassEnabled(value);
    if (value && !_reliability.dndAccessGranted) {
      await DailyReminderService.instance.openDndSettings();
      await _loadReliability();
    }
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

    final progress = (_step + 1) / _totalSteps;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) _goBack();
      },
      child: AcedexAppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Onboarding Header: Back/Close + Step Progress + Counter
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    AcedexBounceable(
                      onTap: _goBack,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cardBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: lineColor),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: _step == 0
                              ? HugeIcons.strokeRoundedCancel01
                              : HugeIcons.strokeRoundedArrowLeft01,
                          size: 18,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.25, end: progress),
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          builder: (_, value, _) => LinearProgressIndicator(
                            value: value,
                            minHeight: 6,
                            backgroundColor: mutedBg,
                            valueColor: AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      '${_step + 1}/$_totalSteps',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: subtext,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),

              // Step Pages
              Expanded(
                child: PageView(
                  controller: _pageCtrl,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildTitleStep(
                      theme: theme,
                      cardBg: cardBg,
                      lineColor: lineColor,
                      accent: accent,
                      accentSoft: accentSoft,
                    ),
                    _buildDurationStep(
                      theme: theme,
                      cardBg: cardBg,
                      mutedBg: mutedBg,
                      lineColor: lineColor,
                      subtext: subtext,
                      accent: accent,
                      accentSoft: accentSoft,
                    ),
                    _buildTasksStep(
                      theme: theme,
                      cardBg: cardBg,
                      mutedBg: mutedBg,
                      lineColor: lineColor,
                      subtext: subtext,
                      accent: accent,
                    ),
                    _buildReminderStep(
                      theme: theme,
                      cardBg: cardBg,
                      mutedBg: mutedBg,
                      lineColor: lineColor,
                      subtext: subtext,
                      accent: accent,
                      accentSoft: accentSoft,
                    ),
                  ],
                ),
              ),

              // Sticky Bottom Action Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: _step < _totalSteps - 1
                    ? AcedexButton(
                        key: const Key('challenge_next_button'),
                        label: _step == 2 &&
                                _tasks.isEmpty &&
                                _taskInputCtrl.text.trim().isEmpty
                            ? 'Skip'
                            : 'Continue',
                        onPressed: _canAdvance ? _goNext : null,
                      )
                    : AcedexButton(
                        key: const Key('challenge_save_button'),
                        label: widget.initial == null
                            ? 'Start Challenge'
                            : 'Save',
                        isLoading: _saving,
                        onPressed: _saving ? null : _submit,
                      ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildStepHeader({
    required ThemeData theme,
    required Color accent,
    required Color accentSoft,
    required dynamic icon,
    required String title,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: accentSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: HugeIcon(icon: icon, size: 24, color: accent),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            height: 1.12,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildTitleStep({
    required ThemeData theme,
    required Color cardBg,
    required Color lineColor,
    required Color accent,
    required Color accentSoft,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(
            theme: theme,
            accent: accent,
            accentSoft: accentSoft,
            icon: HugeIcons.strokeRoundedFlag02,
            title: 'Name your\nchallenge',
          ),
          const SizedBox(height: 28),
          TextField(
            key: const Key('challenge_title_input'),
            controller: _titleCtrl,
            autofocus: widget.initial == null,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _goNext(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: 'EUEE Math Grind',
              counterText: '',
              filled: true,
              fillColor: cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: lineColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: lineColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: accent, width: 1.6),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationStep({
    required ThemeData theme,
    required Color cardBg,
    required Color mutedBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
    required Color accentSoft,
  }) {
    final endStr = _formattedEndDate();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(
            theme: theme,
            accent: accent,
            accentSoft: accentSoft,
            icon: HugeIcons.strokeRoundedCalendar03,
            title: 'Choose\nduration',
          ),
          if (endStr.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Ends $endStr',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: subtext,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          const SizedBox(height: 24),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              for (final p in _presets)
                _buildDurationTile(
                  key: Key('challenge_preset_$p'),
                  label: '$p',
                  unit: 'days',
                  selected: !_isCustomDays && _selectedDays == p,
                  theme: theme,
                  cardBg: cardBg,
                  lineColor: lineColor,
                  subtext: subtext,
                  accent: accent,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _isCustomDays = false;
                      _selectedDays = p;
                    });
                  },
                ),
              _buildDurationTile(
                key: const Key('challenge_preset_custom'),
                label: 'Custom',
                unit: '1–365',
                selected: _isCustomDays,
                theme: theme,
                cardBg: cardBg,
                lineColor: lineColor,
                subtext: subtext,
                accent: accent,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isCustomDays = true);
                },
              ),
            ],
          ),
          if (_isCustomDays) ...[
            const SizedBox(height: 16),
            TextField(
              key: const Key('challenge_custom_days_input'),
              controller: _customDaysCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '45',
                suffixText: 'days',
                filled: true,
                fillColor: cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: lineColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: lineColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: accent, width: 1.6),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDurationTile({
    required Key key,
    required String label,
    required String unit,
    required bool selected,
    required ThemeData theme,
    required Color cardBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return AcedexBounceable(
      onTap: onTap,
      child: AnimatedContainer(
        key: key,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? accent : cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : lineColor,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: label == 'Custom' ? 20 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
                color: selected ? Colors.white : theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              unit,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white.withValues(alpha: 0.85)
                    : subtext,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksStep({
    required ThemeData theme,
    required Color cardBg,
    required Color mutedBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(
            theme: theme,
            accent: accent,
            accentSoft: accentSoft,
            icon: HugeIcons.strokeRoundedCheckList,
            title: 'Plan daily\ntasks',
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('challenge_task_input'),
                  controller: _taskInputCtrl,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addTask(),
                  decoration: InputDecoration(
                    hintText: 'Solve 20 questions',
                    filled: true,
                    fillColor: cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: lineColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: lineColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: accent, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AcedexBounceable(
                onTap: _addTask,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
          if (_tasks.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (var i = 0; i < _tasks.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _tasks[i].title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _tasks.removeAt(i)),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: subtext,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildReminderStep({
    required ThemeData theme,
    required Color cardBg,
    required Color mutedBg,
    required Color lineColor,
    required Color subtext,
    required Color accent,
    required Color accentSoft,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepHeader(
            theme: theme,
            accent: accent,
            accentSoft: accentSoft,
            icon: HugeIcons.strokeRoundedNotification01,
            title: 'Daily reminder',
          ),
          const SizedBox(height: 18),

          // Enable Toggle Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lineColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _reminderEnabled ? _formattedReminderTime : 'Off',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _reminderEnabled ? accent : subtext,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                AcedexToggle(
                  value: _reminderEnabled,
                  onChanged: (v) => setState(() => _reminderEnabled = v),
                ),
              ],
            ),
          ),

          if (_reminderEnabled) ...[
            const SizedBox(height: 14),
            AcedexWheelPickerBox(
              borderRadius: 20,
              bandHeight: 42,
              bandColor: mutedBg,
              backgroundColor: cardBg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: AcedexWheelColumn(
                      width: null,
                      height: 128,
                      itemExtent: 40,
                      perspective: 0.002,
                      selectedFontSize: 20,
                      unselectedFontSize: 15,
                      enableHaptics: true,
                      controller: _hourCtrl,
                      itemCount: 12,
                      selectedIndex: _hour12 - 1,
                      labelBuilder: (i) => (i + 1).toString().padLeft(2, '0'),
                      onChanged: (idx) => setState(() => _hour12 = idx + 1),
                      selectedColor: theme.colorScheme.onSurface,
                      unselectedColor: subtext,
                    ),
                  ),
                  Text(
                    ':',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Expanded(
                    child: AcedexWheelColumn(
                      width: null,
                      height: 128,
                      itemExtent: 40,
                      perspective: 0.002,
                      selectedFontSize: 20,
                      unselectedFontSize: 15,
                      enableHaptics: true,
                      controller: _minCtrl,
                      itemCount: 60,
                      selectedIndex: _minute,
                      labelBuilder: (i) => i.toString().padLeft(2, '0'),
                      onChanged: (idx) => setState(() => _minute = idx),
                      selectedColor: theme.colorScheme.onSurface,
                      unselectedColor: subtext,
                    ),
                  ),
                  Expanded(
                    child: AcedexWheelColumn(
                      width: null,
                      height: 128,
                      itemExtent: 40,
                      perspective: 0.002,
                      selectedFontSize: 20,
                      unselectedFontSize: 15,
                      enableHaptics: true,
                      controller: _periodCtrl,
                      itemCount: 2,
                      selectedIndex: _isPm ? 1 : 0,
                      labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
                      onChanged: (idx) => setState(() => _isPm = idx == 1),
                      selectedColor: theme.colorScheme.onSurface,
                      unselectedColor: subtext,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Reliability Group Card
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: lineColor),
              ),
              child: Column(
                children: [
                  _buildStatusRow(
                    theme: theme,
                    label: 'Notifications',
                    allowed: _reliability.notificationsEnabled,
                    accent: accent,
                    actionLabel: 'Allow',
                    onTap: _requestNotifications,
                  ),
                  Divider(height: 1, color: lineColor),
                  _buildStatusRow(
                    key: const Key('battery_unrestricted_row'),
                    theme: theme,
                    label: 'Unrestricted battery',
                    allowed: _reliability.batteryUnrestricted,
                    accent: accent,
                    actionLabel: 'Allow',
                    onTap: _requestBatteryUnrestricted,
                  ),
                  Divider(height: 1, color: lineColor),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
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
                          onChanged: _toggleSilentBypass,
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
    );
  }

  Widget _buildStatusRow({
    Key? key,
    required ThemeData theme,
    required String label,
    required bool allowed,
    required Color accent,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          if (allowed)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded, size: 17, color: accent),
                const SizedBox(width: 5),
                Text(
                  'Allowed',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            )
          else
            AcedexBounceable(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
