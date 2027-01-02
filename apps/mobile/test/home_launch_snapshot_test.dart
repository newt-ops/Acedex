import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/storage/home_launch_snapshot.dart';

void main() {
  test('HomeLaunchSnapshot persists and reloads cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final saved = HomeLaunchSnapshot(
      unitsMastered: 14,
      totalUnits: 120,
      accuracyPct: 81.5,
      examDateIso: '2027-06-08T06:00:00.000Z',
      walletBalance: 455,
      masteryXp: 610,
      level: 5,
      levelTitle: 'Momentum',
      currentStreak: 9,
      tasks: const [
        {'id': 't1', 'title': 'Vectors', 'subject': 'Physics', 'duration': '30m', 'completed': false}
      ],
      cachedAtIso: '2027-01-02T09:00:00.000Z',
    );

    await HomeLaunchSnapshot.save('usr_42', saved);
    final loaded = await HomeLaunchSnapshot.load('usr_42');

    expect(loaded, isNotNull);
    expect(loaded!.unitsMastered, 14);
    expect(loaded.totalUnits, 120);
    expect(loaded.accuracyPct, 81.5);
    expect(loaded.walletBalance, 455);
    expect(loaded.masteryXp, 610);
    expect(loaded.level, 5);
    expect(loaded.levelTitle, 'Momentum');
    expect(loaded.currentStreak, 9);
    expect(loaded.tasks, hasLength(1));
  });
}
