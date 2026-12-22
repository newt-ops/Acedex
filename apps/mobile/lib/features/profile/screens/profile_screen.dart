import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/student_avatar.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/profile_models.dart';
import '../widgets/about_credits_sheet.dart';
import '../../../core/updater/services/app_update_service.dart';
import '../../../core/updater/widgets/app_update_modal.dart';
import '../widgets/candidate_avatar_picker_sheet.dart';
import '../widgets/edit_registration_sheet.dart';
import '../widgets/share_qr_sheet.dart';
import '../widgets/storage_security_card.dart';

/// Minimalist Candidate Profile Screen (Tab 4: Profile)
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
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    final formattedPhone = EthiopianPhoneInputFormatter.formatInternational(_record.phone);

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 18,
            bottom: MediaQuery.paddingOf(context).bottom + 156,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ==============================================================
              // 1. HEADER & SHARE QR + EDIT TRIGGERS
              // ==============================================================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Profile',
                    style: TextStyle(
                      fontSize: 28,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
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
                                color: accentColor,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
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

              // ==============================================================
              // 2. ACCOUNT IDENTITY (open hierarchy, no pills or pencil clutter)
              // ==============================================================
              Row(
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
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? const [
                                        AppColors.darkPrimary,
                                        AppColors.darkAccentText,
                                      ]
                                    : const [
                                        AppColors.emerald,
                                        AppColors.accentDark,
                                      ],
                              ),
                            ),
                            padding: const EdgeInsets.all(2.5),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? AppColors.darkBackground : Colors.white,
                                  width: 2.0,
                                ),
                              ),
                              child: ValueListenableBuilder<StudentAvatar>(
                                valueListenable: AuthStorage.instance.avatarNotifier,
                                builder: (context, avatar, _) {
                                  return StudentAvatarWidget(
                                    avatar: avatar,
                                    size: 59,
                                    initials: _record.name,
                                  );
                                },
                              ),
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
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
                                size: 16,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedPhone,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: subtextColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_record.gender} · ${_record.grade} · ${_record.stream}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: subtextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.user?.isBetaTester == true) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.science_rounded,
                                  size: 12,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Beta Tester',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ==============================================================
              // 3. ABOUT & CREDITS (Repositioned cleanly under Identity)
              // ==============================================================
              AcedexBounceable(
                onTap: () => AboutCreditsSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedInformationCircle,
                            color: accentColor,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'About & Credits',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        color: subtextColor,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),

              AcedexBounceable(
                onTap: () async {
                  final info = await AppUpdateService.instance.checkForUpdate(
                    ignoreSnooze: true,
                    notifyIfNew: false,
                  );
                  if (!context.mounted) return;
                  final installed =
                      await AppUpdateService.instance.getInstalledInfo();
                  if (!context.mounted) return;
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
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedDownload04,
                            color: accentColor,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Check for Updates',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        color: subtextColor,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ==============================================================
              // 3.6 TEST STREAK ANIMATION
              // ==============================================================
              AcedexBounceable(
                onTap: () {
                  DailyStreakOverlay.show(
                    context,
                    currentStreak: 3,
                    coinsAwarded: 5,
                    weekDays: const [false, false, false, false, true, true, true],
                  );
                },
                child: Container(
                  key: const Key('test_streak_animation_button'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedFire,
                            color: accentColor,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Test Streak Animation',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowRight01,
                        color: subtextColor,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ==============================================================
              // 4. STORAGE & SECURITY
              // ==============================================================
              StorageSecurityCard(onShowToast: _showToast),

              const SizedBox(height: 16),

              // ==============================================================
              // 5. APPEARANCE
              // ==============================================================
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                        fontWeight: FontWeight.w700,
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

              const SizedBox(height: 18),

              // ==============================================================
              // 8. SIGN OUT BUTTON
              // ==============================================================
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

        // Floating Feedback Toast Pill (anchored cleanly above the bottom nav bar)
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
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: cardBg,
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
                            color: accentColor,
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
