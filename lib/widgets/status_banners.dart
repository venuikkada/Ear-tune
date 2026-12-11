import 'package:material_ui/material_ui.dart';

import '../models/eq_settings.dart';
import '../state/app_state.dart';

/// The exact message required when the phone blocks equalizer changes.
const String kUnsupportedMessage =
    'Your phone does not allow sound changes on this device.';

/// A red box with the "not supported" message. Shown only when needed.
class UnsupportedBanner extends StatelessWidget {
  const UnsupportedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.volume_off, color: scheme.onErrorContainer, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                kUnsupportedMessage,
                style: TextStyle(
                  color: scheme.onErrorContainer,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows which headphones/speaker is playing right now.
class CurrentDeviceCard extends StatelessWidget {
  const CurrentDeviceCard({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final output = state.currentOutput;
    final hasSaved = state.currentSavedDevice != null;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(iconForKind(output.kind), size: 36),
        title: Text(
          output.name,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          hasSaved
              ? 'Playing now · has a saved setting'
              : 'Playing now · no saved setting yet',
        ),
        trailing: Icon(
          state.enabled ? Icons.graphic_eq : Icons.do_not_disturb_on_outlined,
          color: state.enabled
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).disabledColor,
        ),
      ),
    );
  }
}

/// Picks a matching icon for a device type.
IconData iconForKind(DeviceKind kind) {
  switch (kind) {
    case DeviceKind.bluetooth:
      return Icons.bluetooth_audio;
    case DeviceKind.wired:
      return Icons.headset;
    case DeviceKind.speaker:
      return Icons.speaker_phone;
  }
}
