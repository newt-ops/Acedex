import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/notifications/daily_reminder_service.dart';
import '../../../../core/offline/offline_outbox_service.dart';
import '../../../../core/offline/offline_vault_service.dart';
import '../../../../core/storage/auth_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../../reminders/screens/daily_reminder_setup_screen.dart';
import 'pin_keypad_sheet.dart';

/// Offline Storage & Account Security Card (Apple iOS Grouped Settings)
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
  bool _isSyncing = false;
  bool _isSynced = false;
  int _vaultBytes = 0;
  int _pendingMutations = 0;
  DateTime? _lastSyncedAt;
  bool _isPinLockEnabled = true;
  bool _isRemindersEnabled = false;
  int _reminderHour = 19;
  int _reminderMinute = 30;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _loadPersistedSecurityPrefs();
    OfflineVaultService.instance.vaultBytesNotifier
        .addListener(_onOfflineMetaChanged);
    OfflineVaultService.instance.lastSyncedNotifier
        .addListener(_onOfflineMetaChanged);
    OfflineOutboxService.instance.pendingCountNotifier
        .addListener(_onOfflineMetaChanged);
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    OfflineVaultService.instance.vaultBytesNotifier
        .removeListener(_onOfflineMetaChanged);
    OfflineVaultService.instance.lastSyncedNotifier
        .removeListener(_onOfflineMetaChanged);
    OfflineOutboxService.instance.pendingCountNotifier
        .removeListener(_onOfflineMetaChanged);
    super.dispose();
  }

  void _onOfflineMetaChanged() {
    if (!mounted) return;
    setState(() {
      _vaultBytes = OfflineVaultService.instance.vaultBytesNotifier.value;
      _lastSyncedAt = OfflineVaultService.instance.lastSyncedNotifier.value;
      _pendingMutations = OfflineOutboxService.instance.pendingCountNotifier.value;
      _isSynced = _lastSyncedAt != null && _pendingMutations == 0;
    });
  }

  Future<void> _loadPersistedSecurityPrefs() async {
    final pinLock = await AuthStorage.instance.isAppPinLockEnabled();
    final remindersOn = await AuthStorage.instance.isDailyReminderEnabled();
    final time = await AuthStorage.instance.getDailyReminderTime();
    await OfflineVaultService.instance.initMetadata();
    await OfflineOutboxService.instance.getQueue();
    if (!mounted) return;
    setState(() {
      _isPinLockEnabled = pinLock;
      _isRemindersEnabled = remindersOn;
      _reminderHour = time.hour;
      _reminderMinute = time.minute;
      _vaultBytes = OfflineVaultService.instance.vaultBytesNotifier.value;
      _lastSyncedAt = OfflineVaultService.instance.lastSyncedNotifier.value;
      _pendingMutations = OfflineOutboxService.instance.pendingCountNotifier.value;
      _isSynced = _lastSyncedAt != null && _pendingMutations == 0;
    });
  }

  String get _offlineStatusSubtitle {
    final sizeLabel = OfflineVaultService.formatBytes(_vaultBytes);
    if (_pendingMutations > 0) {
      return '$sizeLabel • $_pendingMutations pending';
    }
    if (_isSynced || _lastSyncedAt != null) {
      return '$sizeLabel • Synced';
    }
    return sizeLabel;
  }

  String get _formattedReminderTime {
    final isPm = _reminderHour >= 12;
    final hour12 = _reminderHour % 12 == 0 ? 12 : _reminderHour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = _reminderMinute.toString().padLeft(2, '0');
    return '$hh:$mm ${isPm ? 'PM' : 'AM'}';
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    _syncTimer?.cancel();
    setState(() => _isSyncing = true);

    await OfflineOutboxService.instance.flushQueue();
    final result = await OfflineVaultService.instance.syncAll();

    if (!mounted) return;
    setState(() {
      _isSyncing = false;
      _vaultBytes = OfflineVaultService.instance.vaultBytesNotifier.value;
      _lastSyncedAt = OfflineVaultService.instance.lastSyncedNotifier.value;
      _pendingMutations = OfflineOutboxService.instance.pendingCountNotifier.value;
      _isSynced = result.success;
    });

    if (result.success) {
      widget.onShowToast('Offline study pack synced');
    } else {
      widget.onShowToast(result.errorMessage ?? 'Unable to sync offline pack');
    }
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
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoftColor = isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final cardBg = AppColors.mutedSurface(context);

    return AcedexGroupedSection(
      title: 'Storage & Security',
      children: [
        // Row 1: Offline Study Pack
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const AcedexIconTile(icon: HugeIcons.strokeRoundedDownload04),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Offline Study Pack',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _offlineStatusSubtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
              AcedexBounceable(
                onTap: _isSyncing ? null : _handleSync,
                child: Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _isSynced ? accentSoftColor : cardBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _isSynced ? accentColor : lineColor,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: _isSyncing
                      ? AcedexDotsLoader(
                          color: accentColor,
                          dotSize: 3.5,
                          gap: 2.5,
                        )
                      : Text(
                          _isSynced ? 'Synced' : 'Sync',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _isSynced
                                ? accentColor
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),

        // Row 2: App PIN Lock Toggle
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const AcedexIconTile(icon: HugeIcons.strokeRoundedLockPassword),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'App PIN Lock',
                  style: TextStyle(
                    fontSize: 13,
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

        // Row 3: Change PIN
        AcedexBounceable(
          onTap: _openPinSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const AcedexIconTile(icon: HugeIcons.strokeRoundedSecurity),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Change PIN',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight01,
                  color: subtextColor,
                  size: 14,
                ),
              ],
            ),
          ),
        ),

        // Row 4: Daily Reminders Toggle & Custom Time Picker
        InkWell(
          onTap: _openReminderSetupSheet,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const AcedexIconTile(
                  icon: HugeIcons.strokeRoundedNotification01,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Reminders',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (_isRemindersEnabled) ...[
                        const SizedBox(height: 1),
                        Text(
                          _formattedReminderTime,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: subtextColor,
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
