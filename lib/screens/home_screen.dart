import 'package:material_ui/material_ui.dart';

import '../models/presets.dart';
import '../state/app_state.dart';
import '../widgets/gain_bars.dart';
import '../widgets/status_banners.dart';

/// Screen 1: a list of ready-made presets. Tap one to apply it.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenEqualizer,
  });

  final AppState state;
  final VoidCallback onOpenEqualizer;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final active = state.enabled ? state.activePreset : null;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('EarTune', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            const Text(
              'Tap a sound style to use it.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (!state.supported) const UnsupportedBanner(),
            CurrentDeviceCard(state: state),
            const SizedBox(height: 8),

            // One big card per preset.
            for (final preset in kPresets)
              Card(
                // Highlight the preset that is in use right now.
                color: preset == active
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: state.supported
                      ? () => state.applyPreset(preset)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                preset.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(preset.description),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GainBars(gains: preset.gains),
                        const SizedBox(width: 12),
                        Icon(
                          preset == active
                              ? Icons.check_circle
                              : Icons.play_circle_outline,
                          size: 32,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onOpenEqualizer,
              icon: const Icon(Icons.tune),
              label: const Text('Make my own setting'),
            ),
          ],
        );
      },
    );
  }
}
