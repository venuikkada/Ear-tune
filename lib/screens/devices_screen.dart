import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../widgets/gain_bars.dart';
import '../widgets/status_banners.dart';

/// Screen 3: devices with a saved setting.
/// Tap a device to load its setting. Swipe it sideways to delete it.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final devices = state.savedDevices;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'My Devices',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Tap to load. Swipe left or right to delete.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),

            // Shown when nothing has been saved yet.
            if (devices.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.headphones, size: 48),
                      SizedBox(height: 12),
                      Text(
                        'No saved devices yet.\n\nConnect your headphones, '
                        'set the sliders on the Equalizer screen, then tap '
                        '"Save for this device".',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),

            for (var i = 0; i < devices.length; i++)
              Dismissible(
                key: ValueKey(devices[i].id),
                background: const _DeleteBackground(
                  alignment: Alignment.centerLeft,
                ),
                secondaryBackground: const _DeleteBackground(
                  alignment: Alignment.centerRight,
                ),
                onDismissed: (_) {
                  final removed = devices[i];
                  final index = i;
                  state.deleteDevice(removed);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('Deleted ${removed.name}'),
                        action: SnackBarAction(
                          label: 'Undo',
                          onPressed: () => state.restoreDevice(removed, index),
                        ),
                      ),
                    );
                },
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    leading: Icon(iconForKind(devices[i].kind), size: 36),
                    title: Text(
                      devices[i].name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(describeGains(devices[i].gains)),
                    ),
                    trailing: GainBars(gains: devices[i].gains),
                    onTap: () => state.loadDevice(devices[i]),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The red "delete" area shown behind a card while swiping.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignment,
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.delete, color: scheme.onError, size: 32),
    );
  }
}
