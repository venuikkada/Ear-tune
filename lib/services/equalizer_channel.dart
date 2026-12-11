import 'package:flutter/services.dart';

import '../models/eq_settings.dart';

/// Talks to the Android (Kotlin) side of the app.
///
/// Flutter cannot change the phone's sound by itself, so it sends messages
/// over a "channel" to MainActivity.kt, which uses Android's built-in
/// Equalizer (android.media.audiofx.Equalizer).
class EqualizerChannel {
  // These names must match the names in MainActivity.kt exactly.
  static const _methods = MethodChannel('eartune/equalizer');
  static const _deviceEvents = EventChannel('eartune/device_events');

  /// Returns true if this phone lets apps change the sound.
  Future<bool> isSupported() async {
    try {
      return await _methods.invokeMethod<bool>('isSupported') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      // Happens when running on a platform without our Kotlin code.
      return false;
    }
  }

  /// Turns the equalizer on/off and sets the 5 band gains (in dB).
  /// Returns false if Android could not apply it.
  Future<bool> apply({
    required bool enabled,
    required List<double> gains,
  }) async {
    try {
      return await _methods.invokeMethod<bool>('apply', {
            'enabled': enabled,
            'gains': gains,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Asks Android which headphones / speaker is playing sound right now.
  Future<AudioOutput> currentOutput() async {
    try {
      final map = await _methods.invokeMethod<Map>('currentOutput');
      return map == null ? AudioOutput.phoneSpeaker : AudioOutput.fromMap(map);
    } on PlatformException {
      return AudioOutput.phoneSpeaker;
    } on MissingPluginException {
      return AudioOutput.phoneSpeaker;
    }
  }

  /// Sends the list of saved devices to Android, so it can switch settings
  /// automatically even while the app is closed.
  Future<void> syncSavedDevices(String devicesJson) async {
    try {
      await _methods.invokeMethod('syncSavedDevices', {'json': devicesJson});
    } on PlatformException {
      // Not critical: the app still works while it is open.
    } on MissingPluginException {
      // Same as above.
    }
  }

  /// A stream that fires every time headphones connect or disconnect.
  Stream<AudioOutput> outputChanges() {
    return _deviceEvents.receiveBroadcastStream().map(
      (event) => AudioOutput.fromMap(event as Map),
    );
  }
}
