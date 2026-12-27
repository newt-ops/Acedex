import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/notifications/daily_reminder_service.dart';
import '../../../../core/storage/auth_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../../reminders/screens/daily_reminder_setup_screen.dart';
import 'pin_keypad_sheet.dart';

/// Account Security & Daily Reminders Grouped Card.
///
/// Offline/online syncing runs silently in the background via HomeScreen
/// (launch, resume, and periodic foreground heartbeat), so no manual sync
/// button is exposed here.
class StorageSecurityCard extends StatefulWidget {
  final ValueChanged<String> onShowToast;

  const StorageSecurityCard({
    super.key,
    required this.onShowToast,
  });

  @override
  State<StorageSecurityCard> createState() => _StorageSecurityCardState();
}

class _StorageSecurityCardState extends State<StorageSecurityCard> {
  bool _isPinLockEnabled = true;
  bool _isRemindersEnabled = false;
  int _reminderHour = 19;
  int _reminderMinute = 30;

  @override
  void initState() {
    super.initState();
    _loadPersistedSecurityPrefs();
  }

  Future<void> _loadPersistedSecurityPrefs() async {
    final pinLock = await AuthStorage.instance.isAppPinLockEnabled();
    final remindersOn = await AuthStorage.instance.isDailyReminderEnabled();
    final time = await AuthStorage.instance.getDailyReminderTime();
    if (!mounted) return;
    setState(() {
      _isPinLockEnabled = pinLock;
      _isRemindersEnabled = remindersOn;
      _reminderHour = time.hour;
      _reminderMinute = time.minute;
    });
  }

  String get _formattedReminderTime {
    final isPm = _reminderHour >= 12;
    final hour12 = _reminderHour % 12 == 0 ? 12 : _reminderHour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = _reminderMinute.toString().padLeft(2, '0');
    return '$hh:$mm ${isPm ? 'PM' : 'AM'}';
  }

  void _openPinSheet() {
    PinKeypadSheet.show(
      context,
      onShowToast: widget.onShowToast,
    );
  }

  Future<void> _openReminderSetupSheet() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const DailyReminderSetupScreen(
          isOnboardingFlow: false,
        ),
      ),
    );
    await _loadPersistedSecurityPrefs();
    if (result == true && mounted) {
      widget.onShowToast('Daily study reminder updated');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return AcedexGroupedSection(
      title: 'Security & Reminders',
      children: [
        // Row 1: App PIN Lock Toggle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              const AcedexIconTile(icon: HugeIcons.strokeRoundedLockPassword),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  'App PIN Lock',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              AcedexToggle(
                value: _isPinLockEnabled,
                onChanged: (val) async {
                  setState(() => _isPinLockEnabled = val);
                  await AuthStorage.instance.setAppPinLockEnabled(val);
                  if (mounted) {
                    widget.onShowToast(
                      val ? 'App PIN Lock enabled' : 'App PIN Lock disabled',
                    );
                  }
                },
              ),
            ],
          ),
        ),

        // Row 2: Change PIN
        AcedexBounceable(
          onTap: _openPinSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const AcedexIconTile(icon: HugeIcons.strokeRoundedSecurity),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Change PIN',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  color: subtextColor,
                  size: 15,
                ),
              ],
            ),
          ),
        ),

        // Row 3: Daily Reminders Toggle & Custom Time Picker
        InkWell(
          onTap: _openReminderSetupSheet,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                const AcedexIconTile(
                  icon: HugeIcons.strokeRoundedNotification01,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Reminders',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (_isRemindersEnabled) ...[
                        const SizedBox(height: 1),
                        Text(
                          _formattedReminderTime,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: subtextColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AcedexToggle(
                  value: _isRemindersEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final permitted =
                          await DailyReminderService.instance.hasPermission();
                      if (!permitted) {
                        await _openReminderSetupSheet();
                        return;
                      }
                      setState(() => _isRemindersEnabled = true);
                      await AuthStorage.instance.setDailyReminder(
                        enabled: true,
                        hour: _reminderHour,
                        minute: _reminderMinute,
                      );
                      await DailyReminderService.instance.scheduleDailyReminder(
                        hour: _reminderHour,
                        minute: _reminderMinute,
                      );
                    } else {
                      setState(() => _isRemindersEnabled = false);
                      await AuthStorage.instance.setDailyReminder(
                        enabled: false,
                        hour: _reminderHour,
                        minute: _reminderMinute,
                      );
                      await DailyReminderService.instance.cancelDailyReminder();
                    }
                    if (mounted) {
                      widget.onShowToast(
                        val
                            ? 'Daily study reminders on'
                            : 'Daily study reminders off',
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
