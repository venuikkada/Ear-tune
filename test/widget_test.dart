import 'package:eartune/main.dart';
import 'package:eartune/services/storage.dart';
import 'package:eartune/state/app_state.dart';
import 'package:eartune/widgets/status_banners.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_channel.dart';

Future<AppState> makeState({bool supported = true}) async {
  // Pretend we already showed the permission explanation.
  SharedPreferences.setMockInitialValues({'permission_asked': true});
  final state = AppState(
    storage: await Storage.open(),
    channel: FakeChannel(supported: supported),
  );
  await state.init();
  return state;
}

/// Makes the test screen the size of a typical phone (1080 x 2400).
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('home shows presets and tapping one applies it', (tester) async {
    usePhoneScreen(tester);
    final state = await makeState();
    await tester.pumpWidget(EarTuneApp(state: state));

    expect(find.text('Bass Boost'), findsOneWidget);
    expect(find.text('Gaming'), findsOneWidget);

    await tester.tap(find.text('Podcast'));
    await tester.pumpAndSettle();
    expect(state.activePreset?.name, 'Podcast');
    expect(find.text('Podcast applied'), findsOneWidget);
  });

  testWidgets('equalizer screen has 5 sliders and the buttons', (tester) async {
    usePhoneScreen(tester);
    final state = await makeState();
    await tester.pumpWidget(EarTuneApp(state: state));
    await tester.tap(find.text('Equalizer').last);
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsNWidgets(5));
    expect(find.text('14 kHz'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Save for this device'), findsOneWidget);

    await tester.tap(find.text('Save for this device'));
    await tester.pumpAndSettle();
    expect(state.savedDevices.single.name, 'Phone speaker');
  });

  testWidgets('swipe deletes a saved device', (tester) async {
    usePhoneScreen(tester);
    final state = await makeState();
    await state.saveForCurrentDevice();
    await tester.pumpWidget(EarTuneApp(state: state));
    await tester.tap(find.text('My Devices').last);
    await tester.pumpAndSettle();

    await tester.drag(find.text('Phone speaker').last, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(state.savedDevices, isEmpty);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('unsupported phones see the exact message', (tester) async {
    usePhoneScreen(tester);
    final state = await makeState(supported: false);
    await tester.pumpWidget(EarTuneApp(state: state));
    expect(find.text(kUnsupportedMessage), findsOneWidget);
    expect(
      kUnsupportedMessage,
      'Your phone does not allow sound changes on this device.',
    );
  });
}
