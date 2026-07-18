import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifecycle_master/main.dart' as app;
import 'package:lifecycle_master/managers/state_recovery_manager.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Lifecycle Master integration tests', () {
    testWidgets('App launches and dashboard renders', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      expect(find.text('Lifecycle Master Dashboard'), findsOneWidget);
      expect(find.byKey(const Key('lifecycle_state_text')), findsOneWidget);
    });

    testWidgets('State persists across a simulated configuration change '
        '(orientation rotation)', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      const testValue = 'hello persisted state';
      await tester.enterText(
        find.byKey(const Key('persisted_text_field')),
        testValue,
      );
      await tester.pumpAndSettle();

      // Simulate a device rotation by changing the test binding's
      // physical size / orientation.
      final binding = tester.binding;
      final originalSize = binding.window.physicalSize;
      addTearDown(() => binding.window.clearPhysicalSizeTestValue());

      binding.window.physicalSizeTestValue =
          Size(originalSize.height, originalSize.width);
      await tester.pumpAndSettle();

      // The text field should retain its value after the simulated
      // configuration change (widget rebuild), proving state survives.
      expect(find.text(testValue), findsOneWidget);

      // The form value should also have been mirrored into the recovery
      // manager's in-memory snapshot state.
      expect(
        StateRecoveryManager.instance.formData['sample_field'],
        testValue,
      );
    });

    testWidgets('Foreground service start/stop buttons toggle correctly',
        (tester) async {
      app.main();
      await tester.pumpAndSettle();

      final startButton = find.byKey(const Key('start_foreground_service_button'));
      final stopButton = find.byKey(const Key('stop_foreground_service_button'));

      expect(startButton, findsOneWidget);
      expect(stopButton, findsOneWidget);

      await tester.tap(startButton);
      await tester.pumpAndSettle();

      // After starting, the start button should become disabled and the
      // stop button enabled.
      final startWidget = tester.widget<ElevatedButton>(startButton);
      expect(startWidget.onPressed, isNull);
    });

    testWidgets('Scheduling an exact alarm does not throw', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      final scheduleButton = find.byKey(const Key('schedule_alarm_button'));
      expect(scheduleButton, findsOneWidget);

      await tester.tap(scheduleButton);
      await tester.pumpAndSettle();
    });
  });
}
