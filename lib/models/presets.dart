import 'eq_settings.dart';

// The ready-made sound styles shown on the Home screen.
// Each list has 5 numbers, one per band:
//   [60 Hz, 230 Hz, 910 Hz, 3.6 kHz, 14 kHz]
// Positive numbers make that band louder, negative numbers make it softer.

const List<Preset> kPresets = [
  Preset(
    name: 'Flat',
    description: 'No change. The sound as it was recorded.',
    gains: [0, 0, 0, 0, 0],
  ),
  Preset(
    name: 'Bass Boost',
    description: 'Deeper, punchier bass for music and movies.',
    gains: [7, 4, 0, 0, 1],
  ),
  Preset(
    name: 'Vocal Clear',
    description: 'Makes singers and dialogue stand out.',
    gains: [-2, -1, 3, 4, 2],
  ),
  Preset(
    name: 'Podcast',
    description: 'Clear speech with less boom, good for talk shows.',
    gains: [-4, -1, 3, 3, 0],
  ),
  Preset(
    name: 'Gaming',
    description: 'Hear footsteps and effects more clearly.',
    gains: [3, 0, -1, 3, 4],
  ),
];

/// Returns the preset whose gains exactly match [gains], or null if the user
/// has made their own custom setting.
Preset? findMatchingPreset(List<double> gains) {
  for (final preset in kPresets) {
    var same = true;
    for (var i = 0; i < preset.gains.length; i++) {
      if ((preset.gains[i] - gains[i]).abs() > 0.01) {
        same = false;
        break;
      }
    }
    if (same) return preset;
  }
  return null;
}
