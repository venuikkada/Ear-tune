import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../state/app_state.dart';

/// Shows a friendly explanation FIRST, and only then asks Android for the
/// permissions. Android's own pop-up does not say why we need them.
Future<void> askPermissionsWithReason(
  BuildContext context,
  AppState state,
) async {
  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.bluetooth_audio, size: 40),
      title: const Text('Two quick permissions'),
      content: const SingleChildScrollView(
        child: Text(
          'Nearby devices (Bluetooth)\n'
          'EarTune needs this to know which Bluetooth headphones or speaker '
          'just connected, so it can load the sound setting you saved for '
          'that device automatically.\n\n'
          'Notifications\n'
          'While the equalizer is on, Android requires a small notification '
          'so your sound setting keeps working in other apps.\n\n'
          'EarTune never uses the internet and never shares your data.',
          style: TextStyle(fontSize: 16, height: 1.4),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );

  // Remember that we asked, so we do not nag every time the app opens.
  await state.markPermissionAsked();
  if (agreed != true) return;

  // On Android 11 and older these are granted automatically.
  await [Permission.bluetoothConnect, Permission.notification].request();
}
