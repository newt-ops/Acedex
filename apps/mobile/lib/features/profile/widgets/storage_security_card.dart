import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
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
  bool _isPinLockEnabled = true;
  bool _isRemindersEnabled = true;
  Timer? _syncTimer;

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    _syncTimer?.cancel();
    setState(() => _isSyncing = true);
    await Future.delayed(const Duration(milliseconds: 850));
    if (mounted) {
      setState(() {
        _isSyncing = false;
        _isSynced = true;
      });
      widget.onShowToast('Offline study pack synced');

      _syncTimer = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => _isSynced = false);
      });
    }
  }

  void _openPinSheet() {
    PinKeypadSheet.show(
      context,
      onShowToast: widget.onShowToast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoftColor = isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Storage & Security',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),

        // Unified Grouped Settings Card (zero box-inside-box)
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lineColor),
          ),
          child: Column(
            children: [
              // Row 1: Offline Study Pack
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedDownload04,
                        color: theme.colorScheme.onSurface,
                        size: 16,
                      ),
                    ),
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
                            _isSynced ? '142 MB • Synced' : '142 MB',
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
                                  color: _isSynced ? accentColor : theme.colorScheme.onSurface,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: lineColor),

              // Row 2: App PIN Lock Toggle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedLockPassword,
                        color: theme.colorScheme.onSurface,
                        size: 16,
                      ),
                    ),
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
                      onChanged: (val) {
                        setState(() => _isPinLockEnabled = val);
                        widget.onShowToast(
                          val ? 'App PIN Lock enabled' : 'App PIN Lock disabled',
                        );
                      },
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: lineColor),

              // Row 3: Change PIN
              AcedexBounceable(
                onTap: _openPinSheet,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedSecurity,
                          color: theme.colorScheme.onSurface,
                          size: 16,
                        ),
                      ),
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

              Divider(height: 1, color: lineColor),

              // Row 4: Daily Reminders Toggle
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedNotification01,
                        color: theme.colorScheme.onSurface,
                        size: 16,
                      ),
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
                              '07:30 PM',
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
                      onChanged: (val) {
                        setState(() => _isRemindersEnabled = val);
                        widget.onShowToast(
                          val ? 'Daily study reminders on' : 'Daily study reminders off',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
