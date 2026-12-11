import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/eq_settings.dart';
import '../models/presets.dart';
import '../services/equalizer_channel.dart';
import '../services/storage.dart';

/// Holds everything the screens need to show, in one place.
///
/// Screens read values from here and call its methods (for example
/// `applyPreset`). When something changes, it calls `notifyListeners()`
/// so the screens redraw themselves.
class AppState extends ChangeNotifier {
  // Called as AppState(storage: ...). Dart drops the "_" for the name.
  AppState({required this._storage, EqualizerChannel? channel})
    : _channel = channel ?? EqualizerChannel();

  final Storage _storage;
  final EqualizerChannel _channel;
  StreamSubscription<AudioOutput>? _outputSub;

  // ---------- Values the screens show ----------

  /// Does this phone allow apps to change the sound?
  bool supported = true;

  /// Is the equalizer switched on?
  bool enabled = false;

  /// The 5 slider values in dB.
  List<double> gains = List.filled(kBandFrequencies.length, 0.0);

  /// Headphones / speaker playing right now.
  AudioOutput currentOutput = AudioOutput.phoneSpeaker;

  /// Devices the user has saved.
  List<SavedDevice> savedDevices = [];

  /// Light, dark, or follow the phone.
  ThemeMode themeMode = ThemeMode.system;

  /// Short messages for the user (shown as a bar at the bottom).
  /// Screens listen to this and show a SnackBar.
  final ValueNotifier<String?> message = ValueNotifier(null);

  /// The preset that matches the sliders, or null for a custom setting.
  Preset? get activePreset => findMatchingPreset(gains);

  /// The saved entry for the device playing now, if there is one.
  SavedDevice? get currentSavedDevice {
    for (final d in savedDevices) {
      if (d.id == currentOutput.id) return d;
    }
    return null;
  }

  // ---------- Start-up ----------

  /// Loads saved values and starts listening for headphone changes.
  Future<void> init() async {
    gains = _storage.loadGains();
    enabled = _storage.loadEnabled();
    savedDevices = _storage.loadDevices();
    themeMode = _storage.loadThemeMode();

    supported = await _channel.isSupported();
    await _channel.syncSavedDevices(Storage.encodeDevices(savedDevices));
    currentOutput = await _channel.currentOutput();

    // If a saved device is already connected, use its setting.
    final saved = currentSavedDevice;
    if (saved != null) gains = List.of(saved.gains);

    await _push();
    notifyListeners();

    // Every time headphones connect or disconnect, this runs.
    _outputSub = _channel.outputChanges().listen(_onOutputChanged);
  }

  Future<void> _onOutputChanged(AudioOutput output) async {
    if (output.id == currentOutput.id) return;
    currentOutput = output;

    final saved = currentSavedDevice;
    if (saved != null) {
      // A device we know: load its own setting automatically.
      gains = List.of(saved.gains);
      await _storage.saveGains(gains);
      await _push();
      message.value = 'Loaded your setting for ${saved.name}';
    }
    notifyListeners();
  }

  // ---------- Actions the screens call ----------

  /// Home screen: tap a preset. This also switches the equalizer on.
  Future<void> applyPreset(Preset preset) async {
    gains = List.of(preset.gains);
    enabled = true;
    await _storage.saveEnabled(true);
    await _storage.saveGains(gains);
    await _push();
    notifyListeners();
    message.value = '${preset.name} applied';
  }

  /// Equalizer screen: a slider is being dragged.
  /// We change the sound right away so the user hears it live.
  void setGain(int band, double db) {
    gains = List.of(gains)..[band] = clampGain(db);
    _push();
    notifyListeners();
  }

  /// Equalizer screen: the finger lifted off a slider. Now we save.
  Future<void> commitGains() => _storage.saveGains(gains);

  /// Equalizer screen: the On/Off switch.
  Future<void> setEnabled(bool value) async {
    enabled = value;
    await _storage.saveEnabled(value);
    await _push();
    notifyListeners();
  }

  /// Equalizer screen: "Reset" puts every slider back to 0.
  Future<void> reset() async {
    gains = List.filled(kBandFrequencies.length, 0.0);
    await _storage.saveGains(gains);
    await _push();
    notifyListeners();
    message.value = 'All sliders reset to 0';
  }

  /// Equalizer screen: "Save for this device".
  Future<void> saveForCurrentDevice() async {
    final device = SavedDevice(
      id: currentOutput.id,
      name: currentOutput.name,
      kind: currentOutput.kind,
      gains: List.of(gains),
    );
    // Replace the old entry for this device, or add a new one.
    savedDevices = [
      for (final d in savedDevices)
        if (d.id != device.id) d,
      device,
    ];
    await _saveDevices();
    notifyListeners();
    message.value = 'Saved for ${device.name}';
  }

  /// My Devices screen: tap a device to load its setting.
  Future<void> loadDevice(SavedDevice device) async {
    gains = List.of(device.gains);
    enabled = true;
    await _storage.saveEnabled(true);
    await _storage.saveGains(gains);
    await _push();
    notifyListeners();
    message.value = 'Loaded setting for ${device.name}';
  }

  /// My Devices screen: swipe to delete.
  Future<void> deleteDevice(SavedDevice device) async {
    savedDevices = savedDevices.where((d) => d.id != device.id).toList();
    await _saveDevices();
    notifyListeners();
  }

  /// My Devices screen: "Undo" after a delete.
  Future<void> restoreDevice(SavedDevice device, int index) async {
    final list = List.of(savedDevices);
    list.insert(index.clamp(0, list.length), device);
    savedDevices = list;
    await _saveDevices();
    notifyListeners();
  }

  /// Settings screen: light / dark / system.
  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _storage.saveThemeMode(mode);
    notifyListeners();
  }

  // ---------- Permission helper flags ----------

  bool get permissionAsked => _storage.loadPermissionAsked();
  Future<void> markPermissionAsked() => _storage.savePermissionAsked();

  // ---------- Helpers ----------

  /// Sends the current switch + sliders to Android.
  Future<void> _push() async {
    if (!supported) return;
    await _channel.apply(enabled: enabled, gains: gains);
  }

  Future<void> _saveDevices() async {
    final json = await _storage.saveDevices(savedDevices);
    await _channel.syncSavedDevices(json);
  }

  @override
  void dispose() {
    _outputSub?.cancel();
    message.dispose();
    super.dispose();
  }
}
