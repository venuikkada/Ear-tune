import 'package:material_ui/material_ui.dart';

import '../models/eq_settings.dart';

/// One vertical slider for one frequency band.
///
/// Flutter's Slider is horizontal, so we turn it 90 degrees with RotatedBox.
/// Top of the slider = +12 dB (louder), bottom = -12 dB (quieter).
class BandSlider extends StatelessWidget {
  const BandSlider({
    super.key,
    required this.frequency,
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final int frequency;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        // Current value, e.g. "+4 dB".
        Text(
          formatGain(value),
          style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3, // turn so "up" means louder
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 8,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
              ),
              child: Slider(
                value: value,
                min: kMinGainDb,
                max: kMaxGainDb,
                divisions: 24, // 1 dB steps
                label: formatGain(value),
                onChanged: enabled ? onChanged : null,
                onChangeEnd: enabled ? onChangeEnd : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Band name, e.g. "3.6 kHz".
        Text(formatFrequency(frequency), style: textTheme.labelMedium),
      ],
    );
  }
}
