import 'package:eartune/models/eq_settings.dart';
import 'package:eartune/models/presets.dart';
import 'package:eartune/services/storage.dart';
import 'package:eartune/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_channel.dart';

const boat = AudioOutput(
  id: 'bt:Boat Rockerz 450',
  name: 'Boat Rockerz 450',
  kind: DeviceKind.bluetooth,
);

Future<(AppState, FakeChannel)> makeState({bool supported = true}) async {
  final channel = FakeChannel(supported: supported);
  final state = AppState(storage: await Storage.open(), channel: channel);
  await state.init();
  return (state, channel);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('formatting helpers', () {
    expect(formatFrequency(60), '60 Hz');
    expect(formatFrequency(3600), '3.6 kHz');
    expect(formatFrequency(14000), '14 kHz');
    expect(formatGain(4), '+4 dB');
    expect(formatGain(-3), '-3 dB');
    expect(clampGain(20), 12);
  });

  test('all presets have 5 bands inside -12..+12 dB', () {
    expect(kPresets.map((p) => p.name), [
      'Flat',
      'Bass Boost',
      'Vocal Clear',
      'Podcast',
      'Gaming',
    ]);
    for (final p in kPresets) {
      expect(p.gains.length, 5);
      expect(p.gains.every((g) => g >= -12 && g <= 12), isTrue);
    }
  });

  test(
    'applying a preset turns the EQ on and sends gains to Android',
    () async {
      final (state, channel) = await makeState();
      await state.applyPreset(kPresets[1]);
      expect(state.enabled, isTrue);
      expect(channel.lastEnabled, isTrue);
      expect(channel.lastGains, kPresets[1].gains);
      expect(state.activePreset?.name, 'Bass Boost');
    },
  );

  test('reset puts all sliders to 0', () async {
    final (state, _) = await makeState();
    state.setGain(0, 9);
    await state.reset();
    expect(state.gains, [0, 0, 0, 0, 0]);
  });

  test('save, auto-load on connect, and delete a device', () async {
    final (state, channel) = await makeState();

    // Connect Boat headphones, set a custom curve, save it.
    channel.outputs.add(boat);
    await Future<void>.delayed(Duration.zero);
    state.setGain(0, 8);
    await state.saveForCurrentDevice();
    expect(state.savedDevices.single.name, 'Boat Rockerz 450');
    expect(channel.lastDevicesJson, contains('Boat Rockerz 450'));

    // Switch to the phone speaker and change the sliders.
    channel.outputs.add(AudioOutput.phoneSpeaker);
    await Future<void>.delayed(Duration.zero);
    await state.reset();

    // Reconnect Boat: its saved setting loads automatically.
    channel.outputs.add(boat);
    await Future<void>.delayed(Duration.zero);
    expect(state.gains[0], 8);
    expect(channel.lastGains![0], 8);

    // Delete it.
    await state.deleteDevice(state.savedDevices.single);
    expect(state.savedDevices, isEmpty);
  });

  test('settings survive an app restart', () async {
    final (state, _) = await makeState();
    await state.applyPreset(kPresets[2]);
    final (again, _) = await makeState();
    expect(again.enabled, isTrue);
    expect(again.activePreset?.name, 'Vocal Clear');
  });

  test('damaged stored device data does not crash the app', () async {
    SharedPreferences.setMockInitialValues({'saved_devices': 'not json'});
    final (state, _) = await makeState();
    expect(state.savedDevices, isEmpty);
  });
}
