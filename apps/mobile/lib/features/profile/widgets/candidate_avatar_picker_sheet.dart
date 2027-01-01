import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/models/student_avatar.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/offline/offline_outbox_service.dart';
import '../../../../core/services/avatar_presets_service.dart';
import '../../../../core/storage/auth_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../../auth/services/auth_service.dart';

/// Minimalist Bottom Sheet: Profile Photo Picker
/// - Default is always **Initials** (first slot)
/// - `Upload Photo` uses zero-glow [AcedexUploadProgressButton] morphing
/// - Gender-scoped Apple Memojis loaded from offline disk cache (R2 + MongoDB)
/// - Offline changes persist locally and queue in [OfflineOutboxService]
class CandidateAvatarPickerSheet extends StatefulWidget {
  final String studentName;
  final String? gender;
  final ValueChanged<String> onShowToast;

  const CandidateAvatarPickerSheet({
    super.key,
    required this.studentName,
    this.gender,
    required this.onShowToast,
  });

  static Future<void> show(
    BuildContext context, {
    required String studentName,
    String? gender,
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
        gender: gender,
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
  List<AvatarPresetItem> _memojis = const [];
  bool _loadingPresets = true;
  bool _isSaving = false;

  AcedexUploadButtonStatus _uploadStatus = AcedexUploadButtonStatus.idle;
  double _uploadProgress = 0.0;
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    _stagedAvatar = AuthStorage.instance.avatarNotifier.value;
    unawaited(_loadGenderPresets());
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGenderPresets() async {
    final storedProfile = await AuthStorage.instance.getProfile();
    final effectiveGender =
        (widget.gender != null && widget.gender!.trim().isNotEmpty)
        ? widget.gender!
        : (storedProfile?.gender ??
              await AvatarPresetsService.instance.getLastGender());

    // 1. Instant 0ms load from persistent cache
    final cached = await AvatarPresetsService.instance.getCachedPresets(
      effectiveGender,
    );
    if (mounted && cached.isNotEmpty) {
      setState(() {
        _memojis = cached;
        _loadingPresets = false;
      });
    }

    // 2. Refresh from API + download missing image bytes to disk cache
    final fresh = await AvatarPresetsService.instance.fetchAndCachePresets(
      gender: effectiveGender,
      forceRefresh: cached.isEmpty,
    );
    if (mounted) {
      setState(() {
        _memojis = fresh;
        _loadingPresets = false;
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    if (_uploadStatus == AcedexUploadButtonStatus.progress) return;
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();
      final base64Str = base64Encode(bytes);
      final dataUrl = 'data:image/jpeg;base64,$base64Str';

      // Smooth Button-to-Progress morph while uploading to R2
      setState(() {
        _uploadStatus = AcedexUploadButtonStatus.progress;
        _uploadProgress = 0.16;
        _stagedAvatar = StudentAvatar.custom(dataBase64: base64Str);
      });

      _progressTimer?.cancel();
      _progressTimer = Timer.periodic(const Duration(milliseconds: 110), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          if (_uploadProgress < 0.86) {
            _uploadProgress += (0.88 - _uploadProgress) * 0.24;
          }
        });
      });

      try {
        final cloudUrl = await AuthService().uploadMediaImage(
          dataUrl: dataUrl,
          scope: 'avatar',
        );
        _progressTimer?.cancel();
        if (cloudUrl != null && cloudUrl.isNotEmpty) {
          if (mounted) {
            setState(() {
              _stagedAvatar = StudentAvatar.custom(
                dataBase64: base64Str,
                imageUrl: cloudUrl,
              );
              _uploadProgress = 1.0;
              _uploadStatus = AcedexUploadButtonStatus.done;
            });
          }
        } else {
          // Kept locally; will sync automatically via offline outbox on Save
          if (mounted) {
            setState(() {
              _uploadProgress = 1.0;
              _uploadStatus = AcedexUploadButtonStatus.done;
            });
          }
        }
      } catch (_) {
        // Offline! Keep local image staged cleanly; Save queues outbox upload
        _progressTimer?.cancel();
        if (mounted) {
          setState(() {
            _uploadProgress = 1.0;
            _uploadStatus = AcedexUploadButtonStatus.done;
          });
        }
      }

      // Reset morph button back to idle after brief confirmation
      Future<void>.delayed(const Duration(milliseconds: 1300), () {
        if (mounted && _uploadStatus == AcedexUploadButtonStatus.done) {
          setState(() {
            _uploadStatus = AcedexUploadButtonStatus.idle;
            _uploadProgress = 0.0;
          });
        }
      });
    } catch (_) {
      _progressTimer?.cancel();
      if (mounted) {
        setState(() {
          _uploadStatus = AcedexUploadButtonStatus.error;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  Future<void> _saveAvatar() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final finalAvatar = _stagedAvatar;
    final authService = AuthService();

    // Always persist locally immediately so UI updates instantly (online or offline)
    await AuthStorage.instance.saveAvatar(finalAvatar);

    final needsCloudUpload =
        finalAvatar.type == StudentAvatarType.custom &&
        finalAvatar.dataBase64 != null &&
        finalAvatar.dataBase64!.isNotEmpty &&
        (finalAvatar.imageUrl == null || finalAvatar.imageUrl!.isEmpty);

    if (needsCloudUpload) {
      await OfflineOutboxService.instance.enqueue(
        type: 'avatar_photo_upload',
        method: 'POST',
        endpoint: ApiEndpoints.mediaUpload,
        body: {'dataUrl': 'data:image/jpeg;base64,${finalAvatar.dataBase64!}'},
        id: 'avatar_photo_upload',
      );
      unawaited(OfflineOutboxService.instance.flushQueue());
    } else {
      final avatarUrl = finalAvatar.toAvatarUrl();
      try {
        await authService.updateProfile(avatarUrl: avatarUrl);
      } catch (_) {
        // Queue in persistent outbox so it syncs automatically when online!
        await OfflineOutboxService.instance.enqueue(
          type: 'avatar_update',
          method: 'PATCH',
          endpoint: ApiEndpoints.me,
          body: {'avatarUrl': avatarUrl},
          id: 'avatar_update',
        );
      }
    }

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop();
      widget.onShowToast('Profile photo updated');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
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

              // Preview + Button-to-Progress Upload CTA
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
                    child: Center(
                      child: AcedexUploadProgressButton(
                        status: _uploadStatus,
                        progress: _uploadProgress,
                        onPressed: _pickAndUploadImage,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Gender-Scoped Apple Memoji Presets (Initials always first)
              Text(
                'Presets',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: subtextColor,
                ),
              ),
              const SizedBox(height: 10),

              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 14,
                    children: [
                      // Always first: Default Initials
                      _PresetAvatarOption(
                        avatar: StudentAvatar.defaultInitials,
                        label: 'Initials',
                        studentName: widget.studentName,
                        isSelected: _stagedAvatar.isDefaultInitials,
                        accentColor: accentColor,
                        lineColor: lineColor,
                        sheetBg: sheetBg,
                        subtextColor: subtextColor,
                        textColor: theme.colorScheme.onSurface,
                        onTap: () {
                          setState(() {
                            _stagedAvatar = StudentAvatar.defaultInitials;
                          });
                        },
                      ),
                      if (_loadingPresets && _memojis.isEmpty)
                        for (int i = 0; i < 4; i++)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              AcedexSkeletonCircle(size: 54),
                              SizedBox(height: 6),
                              AcedexSkeletonBox(
                                width: 42,
                                height: 10,
                                borderRadius: 999,
                              ),
                            ],
                          )
                      else
                        for (final m in _memojis)
                          _PresetAvatarOption(
                            avatar: StudentAvatar.memoji(
                              id: m.id,
                              imageUrl: m.imageUrl,
                              filePath: m.localPath,
                            ),
                            label: m.label,
                            studentName: widget.studentName,
                            isSelected:
                                _stagedAvatar.type ==
                                    StudentAvatarType.preset &&
                                (_stagedAvatar.presetId == m.id ||
                                    _stagedAvatar.imageUrl == m.imageUrl),
                            accentColor: accentColor,
                            lineColor: lineColor,
                            sheetBg: sheetBg,
                            subtextColor: subtextColor,
                            textColor: theme.colorScheme.onSurface,
                            onTap: () {
                              setState(() {
                                _stagedAvatar = StudentAvatar.memoji(
                                  id: m.id,
                                  imageUrl: m.imageUrl,
                                  filePath: m.localPath,
                                );
                              });
                            },
                          ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Primary Save CTA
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
  final StudentAvatar avatar;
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
    required this.avatar,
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
    return SizedBox(
      width: 62,
      child: Semantics(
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
                      avatar: avatar,
                      size: 48,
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
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
