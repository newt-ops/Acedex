import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/display/flip_clock_tile.dart';
import 'package:acedex/features/home/widgets/hero_countdown_card.dart';

void main() {
  testWidgets('HeroCountdownCard renders 3 flip clock units and honest footer',
      (tester) async {
    final futureTarget = DateTime.now().add(
      const Duration(days: 12, hours: 5, minutes: 34, seconds: 20),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HeroCountdownCard(
              readinessScore: 42,
              targetDate: futureTarget,
            ),
          ),
        ),
      ),
    );

    expect(find.text('STUDY TIME REMAINING'), findsOneWidget);
    expect(find.text('EUEE'), findsOneWidget);
    expect(find.byType(FlipClockTile), findsNWidgets(3));
    expect(find.text('DAYS'), findsOneWidget);
    expect(find.text('HOURS'), findsOneWidget);
    expect(find.text('MINS'), findsOneWidget);
    expect(find.text('SECS'), findsNothing);
    expect(find.text('42% Ready'), findsOneWidget);
    expect(find.text('+4.2% this week'), findsNothing);
  });

  testWidgets('FlipClockTile animates smoothly when value changes in dark mode',
      (tester) async {
    Widget buildTile(String val) => MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 68,
                child: FlipClockTile(
                  value: val,
                  highlightText: true,
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(buildTile('42'));
    expect(find.text('42'), findsNWidgets(2));

    await tester.pumpWidget(buildTile('41'));
    await tester.pump(const Duration(milliseconds: 120));
    // Mid-flip: old top flap and revealed new top flap both visible
    expect(find.text('42'), findsAtLeastNWidgets(1));
    expect(find.text('41'), findsAtLeastNWidgets(1));

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('41'), findsNWidgets(2));

    final sampleText = tester.widget<Text>(find.text('41').first);
    expect(sampleText.style?.color, Colors.white);
  });

  testWidgets('Add widget button shows only when not pinned, syncs target date, and calls requestPinWidget',
      (tester) async {
    const channel = MethodChannel('com.aymen.acedex/countdown_widget');
    final calls = <String>[];
    var pinResult = true;
    var widgetAdded = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'isWidgetAdded') return widgetAdded;
      if (call.method == 'requestPinWidget') {
        if (pinResult) widgetAdded = true;
        return pinResult;
      }
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final futureTarget = DateTime.now().add(const Duration(days: 30));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HeroCountdownCard(
            readinessScore: 50,
            targetDate: futureTarget,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('add_countdown_widget_button')), findsOneWidget);
    expect(find.text('Add Widget'), findsOneWidget);
    expect(calls, containsAll(['syncTargetDate', 'isWidgetAdded']));

    // Fallback instructions dialog when launcher does not support pinning
    calls.clear();
    pinResult = false;
    await tester.tap(find.byKey(const Key('add_countdown_widget_button')));
    await tester.pumpAndSettle();

    expect(calls, containsAll(['syncTargetDate', 'requestPinWidget']));
    expect(find.text('OK'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsNothing);

    // Accepted pin hides the Add Widget button after status refresh
    calls.clear();
    pinResult = true;
    await tester.tap(find.byKey(const Key('add_countdown_widget_button')));
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump();

    expect(calls, containsAll(['syncTargetDate', 'requestPinWidget', 'isWidgetAdded']));
    expect(find.byKey(const Key('add_countdown_widget_button')), findsNothing);
  });

  testWidgets('Add widget button is hidden initially when widget is already added',
      (tester) async {
    const channel = MethodChannel('com.aymen.acedex/countdown_widget');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isWidgetAdded') return true;
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final futureTarget = DateTime.now().add(const Duration(days: 30));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HeroCountdownCard(
            readinessScore: 50,
            targetDate: futureTarget,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('add_countdown_widget_button')), findsNothing);
  });
}
