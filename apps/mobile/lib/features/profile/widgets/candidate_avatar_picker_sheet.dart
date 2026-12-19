import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/models/student_avatar.dart';
import '../../../../core/storage/auth_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../../auth/services/auth_service.dart';

/// Minimalist Bottom Sheet: Profile Photo Picker (Device Upload + 5 Circular Presets)
class CandidateAvatarPickerSheet extends StatefulWidget {
  final String studentName;
  final ValueChanged<String> onShowToast;

  const CandidateAvatarPickerSheet({
    super.key,
    required this.studentName,
    required this.onShowToast,
  });

  static Future<void> show(
    BuildContext context, {
    required String studentName,
    required ValueChanged<String> onShowToast,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => CandidateAvatarPickerSheet(
        studentName: studentName,
        onShowToast: onShowToast,
      ),
    );
  }

  @override
  State<CandidateAvatarPickerSheet> createState() =>
      _CandidateAvatarPickerSheetState();
}

class _CandidateAvatarPickerSheetState
    extends State<CandidateAvatarPickerSheet> {
  late StudentAvatar _stagedAvatar;
  bool _isSaving = false;

  static const List<(String id, String label)> _presets = [
    ('default', 'Student'),
    ('monogram', 'Initials'),
    ('scholar', 'Scholar'),
    ('atom', 'Science'),
    ('crest', 'Honor'),
  ];

  @override
  void initState() {
    super.initState();
    _stagedAvatar = AuthStorage.instance.avatarNotifier.value;
  }

  Future<void> _pickDeviceImage() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 75,
      );
      if (image != null && mounted) {
        final bytes = await image.readAsBytes();
        final base64Str = base64Encode(bytes);
        setState(() {
          _stagedAvatar = StudentAvatar.custom(dataBase64: base64Str);
        });
      }
    } catch (_) {
      // Fallback gracefully if image picker cancels or fails
    }
  }

  Future<void> _saveAvatar() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    var finalAvatar = _stagedAvatar;
    final authService = AuthService();

    // If custom device photo is staged, upload to R2 hierarchical avatar folder first
    if (finalAvatar.type == StudentAvatarType.custom &&
        finalAvatar.dataBase64 != null &&
        finalAvatar.dataBase64!.isNotEmpty &&
        (finalAvatar.imageUrl == null || finalAvatar.imageUrl!.isEmpty)) {
      try {
        final cloudUrl = await authService.uploadMediaImage(
          dataUrl: 'data:image/jpeg;base64,${finalAvatar.dataBase64!}',
          scope: 'avatar',
        );
        if (cloudUrl == null || cloudUrl.isEmpty) {
          throw Exception('Upload returned no URL');
        }
        finalAvatar = StudentAvatar.custom(
          dataBase64: finalAvatar.dataBase64,
          imageUrl: cloudUrl,
        );
      } catch (e) {
        if (mounted) {
          setState(() => _isSaving = false);
          widget.onShowToast('Photo upload failed. Please try again.');
        }
        return;
      }
    }

    await AuthStorage.instance.saveAvatar(finalAvatar);
    try {
      await authService.updateProfile(avatarUrl: finalAvatar.toAvatarUrl());
    } catch (_) {
      // Keep local avatar saved cleanly when offline or during unit tests
    }

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      widget.onShowToast('Candidate photo updated');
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
    final sheetBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: lineColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: lineColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profile Photo',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Semantics(
                    label: 'Close',
                    button: true,
                    child: AcedexBounceable(
                      key: const Key('avatar_picker_close'),
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: lineColor),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedCancel01,
                          color: theme.colorScheme.onSurface,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Compact Preview + Monochrome Secondary Upload Row
              Row(
                children: [
                  StudentAvatarWidget(
                    key: const Key('avatar_staged_preview'),
                    avatar: _stagedAvatar,
                    size: 72,
                    initials: widget.studentName,
                    border: Border.all(color: lineColor, width: 1.5),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AcedexBounceable(
                      onTap: _pickDeviceImage,
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: lineColor),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedUpload01,
                              color: theme.colorScheme.onSurface,
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Upload Photo',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Unified Circular Avatar Presets
              Text(
                'Presets',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: subtextColor,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final p in _presets) ...[
                    Expanded(
                      child: _PresetAvatarOption(
                        presetId: p.$1,
                        label: p.$2,
                        studentName: widget.studentName,
                        isSelected:
                            _stagedAvatar.type == StudentAvatarType.preset &&
                            _stagedAvatar.presetId == p.$1,
                        accentColor: accentColor,
                        lineColor: lineColor,
                        sheetBg: sheetBg,
                        subtextColor: subtextColor,
                        textColor: theme.colorScheme.onSurface,
                        onTap: () {
                          setState(() {
                            _stagedAvatar = StudentAvatar.preset(p.$1);
                          });
                        },
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 20),

              // Single Primary Save CTA
              AcedexBounceable(
                onTap: _isSaving ? null : _saveAvatar,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: _isSaving
                      ? const AcedexDotsLoader(
                          color: Colors.white,
                          dotSize: 5,
                          gap: 4,
                        )
                      : const Text(
                          'Save Photo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetAvatarOption extends StatelessWidget {
  final String presetId;
  final String label;
  final String studentName;
  final bool isSelected;
  final Color accentColor;
  final Color lineColor;
  final Color sheetBg;
  final Color subtextColor;
  final Color textColor;
  final VoidCallback onTap;

  const _PresetAvatarOption({
    required this.presetId,
    required this.label,
    required this.studentName,
    required this.isSelected,
    required this.accentColor,
    required this.lineColor,
    required this.sheetBg,
    required this.subtextColor,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label preset',
      selected: isSelected,
      button: true,
      child: AcedexBounceable(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? accentColor : lineColor,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: StudentAvatarWidget(
                    avatar: StudentAvatar.preset(presetId),
                    size: 46,
                    initials: studentName,
                  ),
                ),
                if (isSelected)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: sheetBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: accentColor,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? textColor : subtextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
