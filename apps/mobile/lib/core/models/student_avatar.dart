/// Avatar presentation mode
enum StudentAvatarType {
  preset,
  custom,
}

/// Student Profile Avatar Model
///
/// Default for every user is always their **initials** (`preset:default`).
/// Additional presets are gender-scoped Apple Memojis fetched from R2/DB
/// and cached locally on disk for instant offline display.
class StudentAvatar {
  final StudentAvatarType type;
  final String presetId;
  final String? dataBase64;
  final String? filePath;
  final String? imageUrl;

  const StudentAvatar({
    this.type = StudentAvatarType.preset,
    this.presetId = 'default',
    this.dataBase64,
    this.filePath,
    this.imageUrl,
  });

  /// Default initials avatar (used for all users until they pick a Memoji or photo)
  static const StudentAvatar defaultInitials = StudentAvatar(
    type: StudentAvatarType.preset,
    presetId: 'default',
  );

  /// Backwards-compatible alias pointing to [defaultInitials].
  static const StudentAvatar defaultSilhouette = defaultInitials;

  /// Initials or Memoji preset constructor
  const StudentAvatar.preset(String id, {this.imageUrl, this.filePath})
      : type = StudentAvatarType.preset,
        presetId = id,
        dataBase64 = null;

  /// Gender-scoped Apple Memoji preset constructor
  const StudentAvatar.memoji({
    required String id,
    required this.imageUrl,
    this.filePath,
  })  : type = StudentAvatarType.preset,
        presetId = id,
        dataBase64 = null;

  /// Custom device image constructor
  const StudentAvatar.custom({this.dataBase64, this.filePath, this.imageUrl})
      : type = StudentAvatarType.custom,
        presetId = 'custom';

  bool get isDefaultInitials =>
      type == StudentAvatarType.preset &&
      (presetId.isEmpty || presetId == 'default' || presetId == 'initials');

  bool get isMemoji =>
      type == StudentAvatarType.preset &&
      !isDefaultInitials &&
      (imageUrl != null && imageUrl!.isNotEmpty ||
          filePath != null && filePath!.isNotEmpty);

  static StudentAvatar fromAvatarUrl(
    String? avatarUrl, {
    String? cachedBase64,
    String? cachedFilePath,
  }) {
    final trimmed = avatarUrl?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed == 'preset:default' ||
        trimmed == 'preset:initials') {
      return StudentAvatar.defaultInitials;
    }
    if (trimmed.startsWith('preset:')) {
      final presetId = trimmed.substring('preset:'.length).trim();
      // Legacy removed presets cleanly reset to initials default
      if (presetId.isEmpty ||
          presetId == 'monogram' ||
          presetId == 'scholar' ||
          presetId == 'atom' ||
          presetId == 'crest') {
        return StudentAvatar.defaultInitials;
      }
      return StudentAvatar.preset(
        presetId,
        filePath: cachedFilePath,
      );
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return StudentAvatar.custom(
        imageUrl: trimmed,
        dataBase64: cachedBase64,
        filePath: cachedFilePath,
      );
    }
    if (trimmed.startsWith('data:image')) {
      final marker = 'base64,';
      final idx = trimmed.indexOf(marker);
      if (idx != -1) {
        final b64 = trimmed.substring(idx + marker.length).trim();
        if (b64.isNotEmpty) {
          return StudentAvatar.custom(dataBase64: b64);
        }
      }
    }
    return StudentAvatar.defaultInitials;
  }

  /// Value persisted to MongoDB `user.avatarUrl`
  String toAvatarUrl() {
    if (type == StudentAvatarType.custom) {
      if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
        return imageUrl!.trim();
      }
      if (dataBase64 != null && dataBase64!.isNotEmpty) {
        return 'data:image/jpeg;base64,$dataBase64';
      }
    }
    // Memoji presets persist their direct R2 URL so web/other devices render immediately
    if (isMemoji && imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return imageUrl!.trim();
    }
    return 'preset:${presetId.isEmpty ? 'default' : presetId}';
  }

  factory StudentAvatar.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'preset';
    final presetId = json['presetId'] as String? ?? 'default';
    if (typeStr != 'custom' &&
        (presetId == 'monogram' ||
            presetId == 'scholar' ||
            presetId == 'atom' ||
            presetId == 'crest')) {
      return StudentAvatar.defaultInitials;
    }
    return StudentAvatar(
      type: typeStr == 'custom'
          ? StudentAvatarType.custom
          : StudentAvatarType.preset,
      presetId: presetId,
      dataBase64: json['dataBase64'] as String?,
      filePath: json['filePath'] as String?,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type == StudentAvatarType.custom ? 'custom' : 'preset',
        'presetId': presetId,
        if (dataBase64 != null) 'dataBase64': dataBase64,
        if (filePath != null) 'filePath': filePath,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  String get label {
    if (type == StudentAvatarType.custom) {
      return 'Custom Photo';
    }
    if (isDefaultInitials) {
      return 'Initials';
    }
    return 'Memoji';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentAvatar &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          presetId == other.presetId &&
          dataBase64 == other.dataBase64 &&
          filePath == other.filePath &&
          imageUrl == other.imageUrl;

  @override
  int get hashCode =>
      type.hashCode ^
      presetId.hashCode ^
      (dataBase64?.hashCode ?? 0) ^
      (filePath?.hashCode ?? 0) ^
      (imageUrl?.hashCode ?? 0);
}
