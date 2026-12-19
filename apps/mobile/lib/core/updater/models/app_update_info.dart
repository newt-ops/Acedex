class AppUpdateInfo {
  final bool updateAvailable;
  final bool forceUpdate;
  final int? minSupportedVersionCode;
  final String storePageUrl;
  final String? latestVersionName;
  final int? latestVersionCode;
  final String? releaseNotes;
  final int? fileSizeBytes;
  final String? notificationTitle;
  final String? notificationBody;

  const AppUpdateInfo({
    required this.updateAvailable,
    required this.forceUpdate,
    this.minSupportedVersionCode,
    required this.storePageUrl,
    this.latestVersionName,
    this.latestVersionCode,
    this.releaseNotes,
    this.fileSizeBytes,
    this.notificationTitle,
    this.notificationBody,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    final latest = json['latestRelease'] as Map<String, dynamic>?;
    final artifact = json['recommendedArtifact'] as Map<String, dynamic>?;
    return AppUpdateInfo(
      updateAvailable: json['updateAvailable'] == true,
      forceUpdate: json['forceUpdate'] == true,
      minSupportedVersionCode: json['minSupportedVersionCode'] is num
          ? (json['minSupportedVersionCode'] as num).toInt()
          : null,
      storePageUrl: (json['storePageUrl'] as String?)?.trim().isNotEmpty == true
          ? (json['storePageUrl'] as String).trim()
          : 'https://acedex.vercel.app/store/acedex',
      latestVersionName: latest?['versionName'] as String?,
      latestVersionCode: latest?['versionCode'] is num
          ? (latest!['versionCode'] as num).toInt()
          : null,
      releaseNotes: latest?['releaseNotes'] as String?,
      fileSizeBytes: artifact?['fileSizeBytes'] is num
          ? (artifact!['fileSizeBytes'] as num).toInt()
          : null,
      notificationTitle: json['notificationTitle'] as String?,
      notificationBody: json['notificationBody'] as String?,
    );
  }

  String get formattedSize {
    final bytes = fileSizeBytes ?? 0;
    if (bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).round()} KB';
    }
    return '$bytes B';
  }
}

class InstalledAppInfo {
  final String packageName;
  final String versionName;
  final int versionCode;
  final String primaryAbi;

  const InstalledAppInfo({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
    required this.primaryAbi,
  });
}
