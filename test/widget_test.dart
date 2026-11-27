import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutterappventilator/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('PatientDetailsPage renders dual Connect and Demo buttons', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Launch Demo Mode'), findsOneWidget);
    expect(find.textContaining('Connect To Machine'), findsOneWidget);
  });

  testWidgets(
    'Demo flow: auto-pass calibration, start ventilation, switch scenarios, open Trend & Log',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      // Launch Demo Mode
      await tester.tap(find.text('Launch Demo Mode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('INITIAL CALIBRATION'), findsOneWidget);
      expect(find.text('DEMO MODE'), findsOneWidget);

      // Quick auto-pass calibration
      await tester.tap(find.text('Quick Auto-Pass All Checks (Demo)'));
      await tester.pump(const Duration(milliseconds: 250));

      // Calibrated monitor screen should now be visible
      expect(find.text('Paw'), findsOneWidget);
      expect(find.text('VT'), findsWidgets);
      expect(find.text('Flow'), findsOneWidget);
      expect(find.text('Trend'), findsOneWidget);
      expect(find.text('Log'), findsOneWidget);

      // Start ventilation via the play button
      expect(find.byKey(const Key('play_icon')), findsOneWidget);
      await tester.tap(find.byKey(const Key('start_pause_button')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Start Ventilation'), findsOneWidget);
      await tester.tap(find.text('YES'));
      await tester.pump(const Duration(milliseconds: 200));

      // Pump several 100ms timer ticks to advance live simulated waveforms
      for (int i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('pause_icon')), findsOneWidget);

      // Open Demo Scenario controls and select High Peak Pressure
      await tester.tap(find.text('DEMO MODE'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Demo Simulator Controls'), findsOneWidget);
      await tester.tap(find.text('High Peak Pressure'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('CLOSE'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('DEMO • HIGH PEAK PRESSURE'), findsOneWidget);

      // Open Trend viewer
      await tester.tap(find.text('Trend'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Return'), findsOneWidget);
      await tester.tap(find.text('Return'));
      await tester.pump(const Duration(milliseconds: 200));

      // Open Machine Log viewer
      await tester.tap(find.text('Log'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Machine Log'), findsOneWidget);
      await tester.tap(find.text('Return'));
      await tester.pump(const Duration(milliseconds: 200));
    },
  );
}
