import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/student_avatar.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../../../core/updater/services/app_update_service.dart';
import '../../../core/updater/widgets/app_update_modal.dart';
import '../models/profile_models.dart';
import '../widgets/about_credits_sheet.dart';
import '../widgets/candidate_avatar_picker_sheet.dart';
import '../widgets/edit_registration_sheet.dart';
import '../widgets/share_qr_sheet.dart';
import '../widgets/storage_security_card.dart';

/// Unified Candidate Profile Screen (Tab 4: Profile)
///
/// Cohesive zero-glow layout:
/// - Compact header row with Share QR & Edit pills
/// - Left-stripe Identity Hero Card with solid emerald avatar ring & candidate ID
/// - Grouped settings: Security & Reminders, Appearance, App
/// - Full-width Sign Out button with confirmation dialog
class ProfileScreen extends StatefulWidget {
  final UserProfile? user;
  final VoidCallback onSignOut;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.onSignOut,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late ProfileCandidateRecord _record;

  String? _toastMessage;
  Timer? _toastTimer;
  late final AnimationController _toastCtrl;
  late final Animation<Offset> _toastSlide;
  late final Animation<double> _toastFade;

  @override
  void initState() {
    super.initState();
    _record = ProfileData.defaultRecord();

    if (widget.user != null) {
      final u = widget.user!;
      if (u.acedexId.isNotEmpty) {
        _record = _record.copyWith(candidateId: u.acedexId);
      }
      if (u.displayName.isNotEmpty) _record.name = u.displayName;
      if (u.phone != null && u.phone!.isNotEmpty) _record.phone = u.phone!;
      if (u.gender != null && u.gender!.isNotEmpty) {
        _record.gender = u.gender!.toLowerCase() == 'female' ? 'Female' : 'Male';
      }
      if (u.grade != null) _record.grade = 'Grade ${u.grade}';
      if (u.stream != null && u.stream!.isNotEmpty) {
        _record.stream = u.stream!.toLowerCase() == 'social'
            ? 'Social Science'
            : 'Natural Science';
      }
    }

    _toastCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _toastSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _toastCtrl, curve: Curves.easeOutCubic));
    _toastFade = CurvedAnimation(parent: _toastCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _toastCtrl.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toastMessage = message);
    _toastCtrl.forward(from: 0);

    _toastTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        _toastCtrl.reverse().then((_) {
          if (mounted && _toastCtrl.isDismissed) {
            setState(() => _toastMessage = null);
          }
        });
      }
    });
  }

  void _openAvatarPicker() {
    CandidateAvatarPickerSheet.show(
      context,
      studentName: _record.name,
      onShowToast: _showToast,
    );
  }

  void _openEditProfile() {
    EditRegistrationSheet.show(
      context,
      record: _record,
      onSaveRecord: (updated) {
        setState(() => _record = updated);
      },
      onShowToast: _showToast,
    );
  }

  Future<void> _openShareQr() async {
    await ShareQrSheet.show(
      context,
      record: _record,
      onShowToast: _showToast,
    );
  }

  Future<void> _checkForUpdates() async {
    final info = await AppUpdateService.instance.checkForUpdate(
      ignoreSnooze: true,
      notifyIfNew: false,
    );
    if (!mounted) return;
    final installed = await AppUpdateService.instance.getInstalledInfo();
    if (!mounted) return;
    if (info != null) {
      await AppUpdateModal.show(
        context,
        info: info,
        currentVersionName: installed.versionName,
      );
    } else {
      AcedexToast.show(
        context,
        message: 'Up to date (v${installed.versionName})',
        type: AcedexToastType.success,
      );
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showAcedexConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Sign out of your account on this device?',
      confirmLabel: 'Sign Out',
      cancelLabel: 'Cancel',
      isDestructive: true,
      icon: const HugeIcon(
        icon: HugeIcons.strokeRoundedLogout01,
        color: Color(0xFFEF4444),
        size: 22,
      ),
    );
    if (confirmed == true && mounted) {
      widget.onSignOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = AppColors.cardBackground(context);
    final raisedBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    final formattedPhone =
        EthiopianPhoneInputFormatter.formatInternational(_record.phone);

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 14,
            bottom: MediaQuery.paddingOf(context).bottom + 148,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Compact Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Profile',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AcedexBounceable(
                        onTap: _openShareQr,
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: lineColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedQrCode,
                                color: accentText,
                                size: 13.5,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Share QR',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AcedexBounceable(
                        onTap: _openEditProfile,
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: surfaceColor,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: lineColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedEdit02,
                                color: theme.colorScheme.onSurface,
                                size: 13.5,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Edit',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. Identity Hero Card (flush 3.5px left emerald accent stripe)
              Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: lineColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: 3.5,
                        child: ColoredBox(color: accentColor),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(17, 16, 16, 16),
                        child: Row(
                          children: [
                            Semantics(
                              label: 'Change profile photo',
                              button: true,
                              child: GestureDetector(
                                onTap: _openAvatarPicker,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: accentColor,
                                          width: 2.0,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(2.5),
                                      child: ValueListenableBuilder<
                                          StudentAvatar>(
                                        valueListenable:
                                            AuthStorage.instance.avatarNotifier,
                                        builder: (context, avatar, _) {
                                          return StudentAvatarWidget(
                                            avatar: avatar,
                                            size: 55,
                                            initials: _record.name,
                                          );
                                        },
                                      ),
                                    ),
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: surfaceColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: lineColor),
                                        ),
                                        alignment: Alignment.center,
                                        child: HugeIcon(
                                          icon: HugeIcons.strokeRoundedCamera01,
                                          color: theme.colorScheme.onSurface,
                                          size: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _record.name,
                                          style: TextStyle(
                                            fontSize: 17.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.35,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Semantics(
                                        label: 'Verified account',
                                        child: Icon(
                                          Icons.verified_rounded,
                                          size: 15.5,
                                          color: accentText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    formattedPhone,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: subtextColor,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${_record.gender} · ${_record.grade} · ${_record.stream}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: subtextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Text(
                                        _record.candidateId,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                          color: accentText,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      if (widget.user?.isBetaTester == true) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accentSoft,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.science_rounded,
                                                size: 10.5,
                                                color: accentText,
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                'Beta Tester',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: accentText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 3. Security & Reminders (no manual sync button — syncs silently)
              StorageSecurityCard(onShowToast: _showToast),

              const SizedBox(height: 16),

              // 4. Appearance
              Container(
                padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: lineColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Center(
                      child: AcedexThemeToggle(
                        style: AcedexThemeToggleStyle.labeled,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 5. Unified App Section
              AcedexGroupedSection(
                title: 'App',
                children: [
                  _ProfileActionRow(
                    icon: HugeIcons.strokeRoundedDownload04,
                    label: 'Check for Updates',
                    onTap: _checkForUpdates,
                  ),
                  _ProfileActionRow(
                    icon: HugeIcons.strokeRoundedInformationCircle,
                    label: 'About & Credits',
                    onTap: () => AboutCreditsSheet.show(context),
                  ),
                  _ProfileActionRow(
                    key: const Key('test_streak_animation_button'),
                    icon: HugeIcons.strokeRoundedFire,
                    label: 'Test Streak Animation',
                    onTap: () {
                      DailyStreakOverlay.show(
                        context,
                        currentStreak: 3,
                        coinsAwarded: 5,
                        weekDays: const [
                          false,
                          false,
                          false,
                          false,
                          true,
                          true,
                          true,
                        ],
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 6. Sign Out
              AcedexButton(
                label: 'Sign Out',
                variant: AcedexButtonVariant.outline,
                size: AcedexButtonSize.md,
                leadingIcon: HugeIcon(
                  icon: HugeIcons.strokeRoundedLogout01,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                  size: 18,
                ),
                isFullWidth: true,
                onPressed: _confirmSignOut,
              ),
            ],
          ),
        ),

        // Floating Feedback Toast Pill (zero glow)
        if (_toastMessage != null)
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 108,
            left: 20,
            right: 20,
            child: IgnorePointer(
              child: SlideTransition(
                position: _toastSlide,
                child: FadeTransition(
                  opacity: _toastFade,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: raisedBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: lineColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: accentText,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _toastMessage!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileActionRow extends StatelessWidget {
  final dynamic icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return AcedexBounceable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            AcedexIconTile(icon: icon),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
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
    );
  }
}
