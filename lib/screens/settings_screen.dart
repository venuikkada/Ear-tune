import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../widgets/permission_prompt.dart';

/// Screen 4: privacy note, app version, theme, and "Rate this app".
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  /// Opens this app's page in the Play Store app,
  /// or in the web browser if the Play Store app is missing.
  Future<void> _rateApp(BuildContext context) async {
    final info = await PackageInfo.fromPlatform();
    final id = info.packageName;
    final storeLink = Uri.parse('market://details?id=$id');
    final webLink = Uri.parse(
      'https://play.google.com/store/apps/details?id=$id',
    );

    final opened = await launchUrl(
      storeLink,
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!opened) {
      await launchUrl(
        webLink,
        mode: LaunchMode.externalApplication,
      ).catchError((_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),

          // ---- Privacy ----
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_outline),
                      SizedBox(width: 8),
                      Text(
                        'Privacy',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'EarTune has no login and does not use the internet. '
                    'Your sound settings and device names are stored only on '
                    'this phone. Nothing is collected, tracked or shared. '
                    'Uninstalling the app deletes everything.',
                    style: TextStyle(fontSize: 16, height: 1.4),
                  ),
                ],
              ),
            ),
          ),

          // ---- Light / dark mode ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appearance',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Auto'),
                        icon: Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode),
                      ),
                    ],
                    selected: {state.themeMode},
                    onSelectionChanged: (s) => state.setThemeMode(s.first),
                  ),
                ],
              ),
            ),
          ),

          // ---- Permissions (in case the user said "Not now") ----
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: const Icon(Icons.bluetooth, size: 32),
              title: const Text(
                'Bluetooth & notification access',
                style: TextStyle(fontSize: 18),
              ),
              subtitle: const Text('Needed for automatic device switching'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => askPermissionsWithReason(context, state),
            ),
          ),

          // ---- Version ----
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: const Icon(Icons.info_outline, size: 32),
              title: const Text('App version', style: TextStyle(fontSize: 18)),
              // FutureBuilder waits for the version to load, then shows it.
              subtitle: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snap) => Text(
                  snap.hasData
                      ? '${snap.data!.version} (build ${snap.data!.buildNumber})'
                      : '...',
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ---- Rate ----
          FilledButton.icon(
            onPressed: () => _rateApp(context),
            icon: const Icon(Icons.star),
            label: const Text('Rate this app'),
          ),
        ],
      ),
    );
  }
}
