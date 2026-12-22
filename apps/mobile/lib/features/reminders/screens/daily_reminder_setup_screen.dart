import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';

/// Onboarding-style daily study reminder setup screen.
/// Prompts user to choose a custom daily reminder time, request OS notification
/// permission via the 'Allow' CTA, and then commit via 'Add reminder' which
/// dispatches an immediate welcome notification and schedules an Android AlarmManager job.
class DailyReminderSetupScreen extends StatefulWidget {
  final UserProfile? user;
  final String? phone;
  final bool isOnboardingFlow;
  final DailyReminderService? reminderService;
  final VoidCallback? onCompleted;

  const DailyReminderSetupScreen({
    super.key,
    this.user,
    this.phone,
    this.isOnboardingFlow = true,
    this.reminderService,
    this.onCompleted,
  });

  @override
  State<DailyReminderSetupScreen> createState() =>
      _DailyReminderSetupScreenState();
}

class _DailyReminderSetupScreenState extends State<DailyReminderSetupScreen>
    with WidgetsBindingObserver {
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;
  late FixedExtentScrollController _periodController;

  int _hour12 = 7; // 1..12
  int _minute = 30; // 0..59
  bool _isPm = true;

  bool _checkingPermission = true;
  bool _hasPermission = false;
  bool _permissionDeniedOnce = false;
  bool _isSubmitting = false;

  DailyReminderService get _service =>
      widget.reminderService ?? DailyReminderService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hourController = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
    _periodController = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
    _initializeState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissionStatus();
    }
  }

  Future<void> _initializeState() async {
    final saved = await AuthStorage.instance.getDailyReminderTime();
    final permitted = await _service.hasPermission();
    if (!mounted) return;

    final isPm = saved.hour >= 12;
    final h12 = saved.hour % 12 == 0 ? 12 : saved.hour % 12;

    setState(() {
      _hour12 = h12;
      _minute = saved.minute;
      _isPm = isPm;
      _hasPermission = permitted;
      _checkingPermission = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_hourController.hasClients) {
        _hourController.jumpToItem(h12 - 1);
      }
      if (_minuteController.hasClients) {
        _minuteController.jumpToItem(saved.minute);
      }
      if (_periodController.hasClients) {
        _periodController.jumpToItem(isPm ? 1 : 0);
      }
    });
  }

  Future<void> _refreshPermissionStatus() async {
    final permitted = await _service.hasPermission();
    if (!mounted) return;
    if (permitted != _hasPermission) {
      setState(() => _hasPermission = permitted);
    }
  }

  int get _hour24 {
    if (_isPm) {
      return _hour12 == 12 ? 12 : _hour12 + 12;
    }
    return _hour12 == 12 ? 0 : _hour12;
  }

  String get _formattedTime {
    final hh = _hour12.toString().padLeft(2, '0');
    final mm = _minute.toString().padLeft(2, '0');
    return '$hh:$mm ${_isPm ? 'PM' : 'AM'}';
  }

  Future<void> _handleAllowTap() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.selectionClick();

    final granted = await _service.requestPermission();
    if (!mounted) return;

    if (granted) {
      setState(() {
        _hasPermission = true;
        _permissionDeniedOnce = false;
        _isSubmitting = false;
      });
    } else {
      final wasDenied = _permissionDeniedOnce;
      setState(() {
        _hasPermission = false;
        _permissionDeniedOnce = true;
        _isSubmitting = false;
      });
      if (wasDenied) {
        await _service.openNotificationSettings();
      } else {
        AcedexToast.show(
          context,
          message: 'Allow notifications to set a reminder',
          type: AcedexToastType.warning,
        );
      }
    }
  }

  Future<void> _handleAddReminderTap() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    final hour24 = _hour24;
    await AuthStorage.instance.setDailyReminder(
      enabled: true,
      hour: hour24,
      minute: _minute,
    );

    final effectivePhone =
        widget.phone ??
        widget.user?.phone ??
        await AuthStorage.instance.getLastPhone();
    if (effectivePhone != null && effectivePhone.isNotEmpty) {
      await AuthStorage.instance.setNeedsReminderOnboarding(
        effectivePhone,
        false,
      );
    }

    await _service.scheduleDailyReminder(hour: hour24, minute: _minute);
    await _service.showWelcomeNotification(hour: hour24, minute: _minute);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (widget.onCompleted != null) {
      widget.onCompleted!();
      return;
    }

    if (widget.isOnboardingFlow) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/home',
        (route) => false,
        arguments: widget.user,
      );
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleNeverAskAgainTap() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.selectionClick();

    final effectivePhone =
        widget.phone ??
        widget.user?.phone ??
        await AuthStorage.instance.getLastPhone();
    if (effectivePhone != null && effectivePhone.isNotEmpty) {
      await AuthStorage.instance.setNeverAskReminder(effectivePhone, true);
      await AuthStorage.instance.setNeedsReminderOnboarding(
        effectivePhone,
        false,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (widget.onCompleted != null) {
      widget.onCompleted!();
      return;
    }

    if (widget.isOnboardingFlow) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/home',
        (route) => false,
        arguments: widget.user,
      );
    } else {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = AppColors.appBackground(context);
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor = isDark
        ? AppColors.darkSubtext
        : AppColors.lightSubtext;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;

    return PopScope(
      canPop: !widget.isOnboardingFlow,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isOnboardingFlow)
                  Align(
                    alignment: Alignment.centerRight,
                    child: AcedexBounceable(
                      onTap: () => Navigator.of(context).pop(false),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: lineColor),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedCancel01,
                          size: 18,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 16),

                const Spacer(flex: 2),

                // Hero Icon
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: accentSoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.25),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedNotification01,
                      size: 30,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Daily Reminder',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),

                // Live Formatted Time Readout
                Text(
                  _formattedTime,
                  key: const Key('reminder_selected_time'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0,
                    color: accentColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),

                const SizedBox(height: 28),

                // Custom 3-Column Wheel Picker (Hour : Minute : AM/PM)
                AcedexWheelPickerBox(
                  borderRadius: 24,
                  bandHeight: 46,
                  bandColor: mutedBg,
                  backgroundColor: surfaceColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AcedexWheelColumn(
                          width: null,
                          height: 156,
                          itemExtent: 44,
                          perspective: 0.002,
                          selectedFontSize: 22,
                          unselectedFontSize: 16,
                          enableHaptics: true,
                          controller: _hourController,
                          itemCount: 12,
                          selectedIndex: _hour12 - 1,
                          labelBuilder: (i) =>
                              (i + 1).toString().padLeft(2, '0'),
                          onChanged: (idx) => setState(() => _hour12 = idx + 1),
                          selectedColor: theme.colorScheme.onSurface,
                          unselectedColor: subtextColor,
                        ),
                      ),
                      Text(
                        ':',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Expanded(
                        child: AcedexWheelColumn(
                          width: null,
                          height: 156,
                          itemExtent: 44,
                          perspective: 0.002,
                          selectedFontSize: 22,
                          unselectedFontSize: 16,
                          enableHaptics: true,
                          controller: _minuteController,
                          itemCount: 60,
                          selectedIndex: _minute,
                          labelBuilder: (i) => i.toString().padLeft(2, '0'),
                          onChanged: (idx) => setState(() => _minute = idx),
                          selectedColor: theme.colorScheme.onSurface,
                          unselectedColor: subtextColor,
                        ),
                      ),
                      Expanded(
                        child: AcedexWheelColumn(
                          width: null,
                          height: 156,
                          itemExtent: 44,
                          perspective: 0.002,
                          selectedFontSize: 22,
                          unselectedFontSize: 16,
                          enableHaptics: true,
                          controller: _periodController,
                          itemCount: 2,
                          selectedIndex: _isPm ? 1 : 0,
                          labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
                          onChanged: (idx) => setState(() => _isPm = idx == 1),
                          selectedColor: theme.colorScheme.onSurface,
                          unselectedColor: subtextColor,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 3),

                // Dynamic CTA: 'Allow' -> 'Add reminder'
                AcedexButton(
                  label: _hasPermission ? 'Add reminder' : 'Allow',
                  isLoading: _checkingPermission || _isSubmitting,
                  onPressed: (_checkingPermission || _isSubmitting)
                      ? null
                      : (_hasPermission
                            ? _handleAddReminderTap
                            : _handleAllowTap),
                ),

                if (widget.isOnboardingFlow) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      key: const Key('reminder_never_ask_again'),
                      onPressed: _isSubmitting ? null : _handleNeverAskAgainTap,
                      style: TextButton.styleFrom(
                        foregroundColor: subtextColor,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      child: const Text(
                        'Never ask again',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
