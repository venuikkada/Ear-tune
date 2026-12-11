import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'screens/devices_screen.dart';
import 'screens/equalizer_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/demo_channel.dart';
import 'services/storage.dart';
import 'state/app_state.dart';
import 'widgets/demo_bar.dart';
import 'widgets/permission_prompt.dart';

/// The app starts here.
Future<void> main() async {
  // Needed before we use plugins (like storage) in main().
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await Storage.open();

  // In a web browser we run a preview with pretend devices (see
  // demo_channel.dart). On a phone we use the real Android equalizer.
  final demo = kIsWeb ? DemoChannel() : null;
  final state = AppState(storage: storage, channel: demo);
  await state.init();

  runApp(EarTuneApp(state: state, demo: demo));
}

/// The top-level widget: sets the colours (light and dark) and the home page.
class EarTuneApp extends StatelessWidget {
  const EarTuneApp({super.key, required this.state, this.demo});

  final AppState state;

  /// Only set in the web preview.
  final DemoChannel? demo;

  // One colour seed creates a full matching palette for light and dark mode.
  static const _seed = Color(0xFF00897B); // teal

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder redraws when AppState calls notifyListeners().
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'EarTune',
        debugShowCheckedModeBanner: false,
        themeMode: state.themeMode,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        home: MainShell(state: state, demo: demo),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      // Big, easy-to-tap buttons everywhere.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56),
          textStyle: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}

/// Holds the bottom navigation bar and switches between the 4 screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.state, this.demo});

  final AppState state;
  final DemoChannel? demo;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Show messages from AppState as a SnackBar at the bottom.
    widget.state.message.addListener(_showMessage);

    // After the first frame is drawn, explain and ask for permissions once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The web preview has no Android permissions to ask for.
      if (widget.demo == null && !widget.state.permissionAsked) {
        askPermissionsWithReason(context, widget.state);
      }
    });
  }

  @override
  void dispose() {
    widget.state.message.removeListener(_showMessage);
    super.dispose();
  }

  void _showMessage() {
    final text = widget.state.message.value;
    if (text == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          // Short, so it does not cover the buttons for long.
          duration: const Duration(seconds: 2),
        ),
      );
    widget.state.message.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        state: widget.state,
        onOpenEqualizer: () => setState(() => _tab = 1),
      ),
      EqualizerScreen(state: widget.state),
      DevicesScreen(state: widget.state),
      SettingsScreen(state: widget.state),
    ];

    return Scaffold(
      // IndexedStack keeps each screen alive when switching tabs.
      body: SafeArea(
        child: Column(
          children: [
            // Web preview only: buttons to pretend a device connected.
            if (widget.demo != null)
              DemoBar(demo: widget.demo!, state: widget.state),
            Expanded(
              child: IndexedStack(index: _tab, children: screens),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.equalizer_outlined),
            selectedIcon: Icon(Icons.equalizer),
            label: 'Equalizer',
          ),
          NavigationDestination(
            icon: Icon(Icons.headphones_outlined),
            selectedIcon: Icon(Icons.headphones),
            label: 'My Devices',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
