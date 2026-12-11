import 'package:material_ui/material_ui.dart';

import '../services/demo_channel.dart';
import '../state/app_state.dart';
import 'status_banners.dart';

/// The strip at the top of the web preview. Tap a device to pretend it
/// just connected, the same as turning on your Bluetooth earbuds.
class DemoBar extends StatelessWidget {
  const DemoBar({super.key, required this.demo, required this.state});

  final DemoChannel demo;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Material(
        color: scheme.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Web preview: sound does not change in a browser. '
                'Tap a device to pretend it connected:',
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
              const SizedBox(height: 6),
              // Wrap moves buttons onto a new line when space runs out,
              // so every device is visible on small screens.
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final d in DemoChannel.devices)
                    ChoiceChip(
                      avatar: Icon(iconForKind(d.kind), size: 18),
                      label: Text(d.name),
                      selected: state.currentOutput.id == d.id,
                      onSelected: (_) => demo.connect(d),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
