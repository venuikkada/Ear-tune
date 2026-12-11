import 'package:eartune/main.dart';
import 'package:eartune/services/demo_channel.dart';
import 'package:eartune/services/storage.dart';
import 'package:eartune/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('web preview: saved Bluetooth setting loads on connect', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    final demo = DemoChannel();
    final state = AppState(storage: await Storage.open(), channel: demo);
    await state.init();
    await tester.pumpWidget(EarTuneApp(state: state, demo: demo));

    // "Connect" the boAt earbuds, pick Bass Boost, save it.
    await tester.tap(find.widgetWithText(ChoiceChip, 'boAt Rockerz 450'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bass Boost'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equalizer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save for this device'));
    await tester.pumpAndSettle();
    // Wait for the "Saved" message to go away.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Switch to the phone speaker and reset.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Phone speaker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(state.gains, [0, 0, 0, 0, 0]);

    // Reconnect boAt: Bass Boost comes back by itself.
    await tester.tap(find.widgetWithText(ChoiceChip, 'boAt Rockerz 450'));
    await tester.pumpAndSettle();
    expect(state.activePreset?.name, 'Bass Boost');
  });
}
