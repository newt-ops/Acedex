import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/student_avatar.dart';
import '../../theme/app_colors.dart';

/// Reusable Apple-Style Student Avatar Component
///
/// Default for ALL users is always their crisp **initials**.
/// Supports disk-cached Apple Memoji presets (instant offline display),
/// custom base64/file photos, and R2 URLs.
class StudentAvatarWidget extends StatelessWidget {
  final StudentAvatar avatar;
  final double size;
  final String? initials;
  final BoxBorder? border;

  const StudentAvatarWidget({
    super.key,
    required this.avatar,
    this.size = 44,
    this.initials,
    this.border,
  });

  String _resolveInitials() {
    final raw = (initials ?? '').trim();
    if (raw.isEmpty) return 'A';
    final parts = raw.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return raw.substring(0, raw.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, border: border),
      child: ClipOval(child: _buildAvatarContent(isDark)),
    );
  }

  Widget _buildAvatarContent(bool isDark) {
    // 1. Default initials for every user
    if (avatar.isDefaultInitials) {
      return _buildInitials(isDark);
    }

    // 2. Fast local disk-cached file (works 0ms offline for both Memojis & photos)
    if (avatar.filePath != null && avatar.filePath!.isNotEmpty) {
      final file = File(avatar.filePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildNetworkOrMemory(isDark),
        );
      }
    }

    return _buildNetworkOrMemory(isDark);
  }

  Widget _buildNetworkOrMemory(bool isDark) {
    if (avatar.dataBase64 != null && avatar.dataBase64!.isNotEmpty) {
      try {
        var cleanBase64 = avatar.dataBase64!;
        if (cleanBase64.contains(',')) {
          cleanBase64 = cleanBase64.split(',').last;
        }
        final bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildInitials(isDark),
        );
      } catch (_) {
        return _buildInitials(isDark);
      }
    }

    if (avatar.imageUrl != null &&
        avatar.imageUrl!.trim().isNotEmpty &&
        (avatar.imageUrl!.startsWith('http://') ||
            avatar.imageUrl!.startsWith('https://'))) {
      return Image.network(
        avatar.imageUrl!.trim(),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildInitials(isDark),
      );
    }

    return _buildInitials(isDark);
  }

  Widget _buildInitials(bool isDark) {
    final text = _resolveInitials();
    return Container(
      width: size,
      height: size,
      color: isDark ? AppColors.darkAccentSoft : AppColors.lightAccentSoft,
      alignment: Alignment.center,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: isDark ? AppColors.darkAccentText : AppColors.accentLight,
          fontWeight: FontWeight.w800,
          fontSize: size * (text.length == 1 ? 0.44 : 0.37),
          letterSpacing: -0.4,
          height: 1.0,
        ),
      ),
    );
  }
}
