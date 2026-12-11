import 'dart:async';

import '../models/eq_settings.dart';
import 'equalizer_channel.dart';

/// A pretend Android side, used for the web preview.
///
/// A web browser cannot change a phone's sound, so in the preview the
/// sliders do not change real audio. Instead, the user taps buttons to
/// "connect" pretend headphones, and the app behaves exactly as it would
/// on a phone: saved settings load automatically.
class DemoChannel implements EqualizerChannel {
  /// Pretend devices the user can "connect" in the preview.
  static const devices = [
    AudioOutput(
      id: 'bt:boAt Rockerz 450',
      name: 'boAt Rockerz 450',
      kind: DeviceKind.bluetooth,
    ),
    AudioOutput(
      id: 'bt:Realme Buds T300',
      name: 'Realme Buds T300',
      kind: DeviceKind.bluetooth,
    ),
    AudioOutput(
      id: 'wired:Wired headphones',
      name: 'Wired headphones',
      kind: DeviceKind.wired,
    ),
    AudioOutput.phoneSpeaker,
  ];

  AudioOutput _current = AudioOutput.phoneSpeaker;
  final _changes = StreamController<AudioOutput>.broadcast();

  /// The pretend device that is "connected" now.
  AudioOutput get current => _current;

  /// Called by the preview buttons to pretend a device connected.
  void connect(AudioOutput output) {
    _current = output;
    _changes.add(output);
  }

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<bool> apply({
    required bool enabled,
    required List<double> gains,
  }) async => true;

  @override
  Future<AudioOutput> currentOutput() async => _current;

  @override
  Future<void> syncSavedDevices(String devicesJson) async {}

  @override
  Stream<AudioOutput> outputChanges() => _changes.stream;
}
