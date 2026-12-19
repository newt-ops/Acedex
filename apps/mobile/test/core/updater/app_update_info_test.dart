import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/updater/models/app_update_info.dart';

void main() {
  group('AppUpdateInfo', () {
    test('parses available update response correctly', () {
      final info = AppUpdateInfo.fromJson({
        'updateAvailable': true,
        'forceUpdate': true,
        'minSupportedVersionCode': 24,
        'storePageUrl': 'https://acedex.vercel.app/store/acedex',
        'latestRelease': {
          'versionName': '2.6.0',
          'versionCode': 25,
          'releaseNotes': 'Faster offline sync.',
        },
        'recommendedArtifact': {
          'fileSizeBytes': 24 * 1024 * 1024,
        },
        'notificationTitle': 'Acedex v2.6.0 available',
        'notificationBody': 'Tap to download.',
      });

      expect(info.updateAvailable, isTrue);
      expect(info.forceUpdate, isTrue);
      expect(info.latestVersionName, '2.6.0');
      expect(info.latestVersionCode, 25);
      expect(info.formattedSize, '24.0 MB');
      expect(info.storePageUrl, 'https://acedex.vercel.app/store/acedex');
    });

    test('handles missing optional fields safely', () {
      final info = AppUpdateInfo.fromJson({
        'updateAvailable': false,
        'forceUpdate': false,
      });

      expect(info.updateAvailable, isFalse);
      expect(info.forceUpdate, isFalse);
      expect(info.formattedSize, '');
      expect(info.storePageUrl, contains('/store/acedex'));
    });
  });
}
