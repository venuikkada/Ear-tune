// Simple data classes used across the app.
//
// "Gain" means how much louder (+) or quieter (-) one frequency band is,
// measured in decibels (dB). 0 dB means "no change".

/// The 5 frequency bands shown on the Equalizer screen, in Hertz (Hz).
/// Low numbers = bass, middle numbers = voices, high numbers = treble.
const List<int> kBandFrequencies = [60, 230, 910, 3600, 14000];

/// Lowest and highest gain a slider can reach, in dB.
const double kMinGainDb = -12;
const double kMaxGainDb = 12;

/// Turns 3600 into "3.6 kHz" and 230 into "230 Hz" for display.
String formatFrequency(int hz) {
  if (hz >= 1000) {
    final khz = hz / 1000;
    // Show "14 kHz" instead of "14.0 kHz".
    final text = khz == khz.roundToDouble()
        ? khz.toStringAsFixed(0)
        : khz.toStringAsFixed(1);
    return '$text kHz';
  }
  return '$hz Hz';
}

/// Turns 3.0 into "+3 dB" and -2.0 into "-2 dB".
String formatGain(double db) {
  final rounded = db.round();
  return rounded > 0 ? '+$rounded dB' : '$rounded dB';
}

/// Keeps a gain inside the allowed -12..+12 range.
double clampGain(double db) => db.clamp(kMinGainDb, kMaxGainDb).toDouble();

/// A named list of 5 gains, like "Bass Boost".
class Preset {
  final String name;
  final String description;
  final List<double> gains;

  const Preset({
    required this.name,
    required this.description,
    required this.gains,
  });
}

/// What kind of audio output a device is.
enum DeviceKind { bluetooth, wired, speaker }

/// Information about the audio output that is playing right now.
/// This comes from the Android side (see MainActivity.kt).
class AudioOutput {
  /// A stable id we use as the key when saving, e.g. "bt:Boat Rockerz 450".
  final String id;

  /// The friendly name shown to the user, e.g. "Boat Rockerz 450".
  final String name;
  final DeviceKind kind;

  const AudioOutput({required this.id, required this.name, required this.kind});

  /// The phone's own speaker, used when nothing is plugged in or connected.
  static const phoneSpeaker = AudioOutput(
    id: 'speaker',
    name: 'Phone speaker',
    kind: DeviceKind.speaker,
  );

  /// Builds an AudioOutput from the map Android sends us.
  factory AudioOutput.fromMap(Map<dynamic, dynamic> map) {
    return AudioOutput(
      id: map['id'] as String? ?? 'speaker',
      name: map['name'] as String? ?? 'Phone speaker',
      kind: _kindFromString(map['kind'] as String?),
    );
  }
}

/// One device the user saved, with its own 5 gains.
class SavedDevice {
  final String id;
  final String name;
  final DeviceKind kind;
  final List<double> gains;

  const SavedDevice({
    required this.id,
    required this.name,
    required this.kind,
    required this.gains,
  });

  /// Converts to a plain map so we can store it as JSON text.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'gains': gains,
  };

  /// Rebuilds a SavedDevice from stored JSON.
  /// Missing or broken values fall back to safe defaults.
  factory SavedDevice.fromJson(Map<String, dynamic> json) {
    final rawGains = (json['gains'] as List?) ?? const [];
    final gains = List<double>.generate(
      kBandFrequencies.length,
      (i) => i < rawGains.length
          ? clampGain((rawGains[i] as num).toDouble())
          : 0.0,
    );
    return SavedDevice(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Unknown device',
      kind: _kindFromString(json['kind'] as String?),
      gains: gains,
    );
  }
}

DeviceKind _kindFromString(String? value) {
  switch (value) {
    case 'bluetooth':
      return DeviceKind.bluetooth;
    case 'wired':
      return DeviceKind.wired;
    default:
      return DeviceKind.speaker;
  }
}
