import 'package:material_ui/material_ui.dart';

import '../models/eq_settings.dart';
import '../state/app_state.dart';
import '../widgets/band_slider.dart';
import '../widgets/status_banners.dart';

/// Screen 2: five sliders, an On/Off switch, Reset, and Save for this device.
class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        // Sliders only work if the phone allows it.
        final canEdit = state.supported;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Equalizer',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              if (!state.supported) const UnsupportedBanner(),

              // Big On/Off switch.
              Card(
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Text(
                    state.enabled ? 'Equalizer is ON' : 'Equalizer is OFF',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text('Playing on: ${state.currentOutput.name}'),
                  value: state.enabled,
                  onChanged: canEdit ? state.setEnabled : null,
                ),
              ),
              const SizedBox(height: 8),

              // The 5 vertical sliders, side by side.
              Expanded(
                child: Opacity(
                  // Faded look when the equalizer is off.
                  opacity: state.enabled ? 1 : 0.5,
                  child: Row(
                    children: [
                      for (var i = 0; i < kBandFrequencies.length; i++)
                        Expanded(
                          child: BandSlider(
                            frequency: kBandFrequencies[i],
                            value: state.gains[i],
                            enabled: canEdit,
                            onChanged: (v) => state.setGain(i, v),
                            onChangeEnd: (_) => state.commitGains(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bottom buttons, full width so they are easy to tap.
              FilledButton.icon(
                onPressed: canEdit ? state.saveForCurrentDevice : null,
                icon: const Icon(Icons.save),
                label: const Text('Save for this device'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: canEdit ? state.reset : null,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset'),
              ),
            ],
          ),
        );
      },
    );
  }
}
