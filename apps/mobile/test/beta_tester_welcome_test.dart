import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/features/onboarding/widgets/beta_tester_welcome_screen.dart';

void main() {
  testWidgets('BetaTesterWelcomeGate displays once and persists dismissal', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: BetaTesterWelcomeGate(
          initiallySeen: false,
          child: Scaffold(body: Text('Main App')),
        ),
      ),
    );

    expect(find.text('BETA VERSION'), findsOneWidget);
    expect(find.text('Welcome, Beta Tester'), findsOneWidget);
    expect(find.text('Main App'), findsNothing);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Main App'), findsOneWidget);
    expect(find.text('Welcome, Beta Tester'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kBetaNoticeSeenPrefKey), isTrue);
  });

  testWidgets('BetaTesterWelcomeGate skips notice when already seen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BetaTesterWelcomeGate(
          initiallySeen: true,
          child: Scaffold(body: Text('Main App')),
        ),
      ),
    );

    expect(find.text('Main App'), findsOneWidget);
    expect(find.text('Welcome, Beta Tester'), findsNothing);
  });
}
