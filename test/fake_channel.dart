import 'dart:async';

import 'package:eartune/models/eq_settings.dart';
import 'package:eartune/services/equalizer_channel.dart';

/// A pretend Android side, so tests can run on a computer.
class FakeChannel implements EqualizerChannel {
  FakeChannel({this.supported = true});

  bool supported;
  AudioOutput output = AudioOutput.phoneSpeaker;
  final outputs = StreamController<AudioOutput>.broadcast();

  bool? lastEnabled;
  List<double>? lastGains;
  String? lastDevicesJson;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> apply({
    required bool enabled,
    required List<double> gains,
  }) async {
    lastEnabled = enabled;
    lastGains = List.of(gains);
    return supported;
  }

  @override
  Future<AudioOutput> currentOutput() async => output;

  @override
  Future<void> syncSavedDevices(String devicesJson) async {
    lastDevicesJson = devicesJson;
  }

  @override
  Stream<AudioOutput> outputChanges() => outputs.stream;
}
