import 'dart:convert';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/eq_settings.dart';

/// Saves and loads everything on the phone itself using SharedPreferences.
/// Nothing is ever sent to the internet.
class Storage {
  // The names ("keys") under which each value is stored.
  static const _kGains = 'current_gains';
  static const _kEnabled = 'eq_enabled';
  static const _kDevices = 'saved_devices';
  static const _kPermissionAsked = 'permission_asked';
  static const _kThemeMode = 'theme_mode';

  final SharedPreferences _prefs;
  Storage._(this._prefs);

  /// Call once at app start.
  static Future<Storage> open() async {
    return Storage._(await SharedPreferences.getInstance());
  }

  // ---- Current slider positions ----

  List<double> loadGains() {
    final stored = _prefs.getStringList(_kGains);
    if (stored == null || stored.length != kBandFrequencies.length) {
      return List.filled(kBandFrequencies.length, 0.0);
    }
    return stored.map((s) => clampGain(double.tryParse(s) ?? 0)).toList();
  }

  Future<void> saveGains(List<double> gains) =>
      _prefs.setStringList(_kGains, gains.map((g) => g.toString()).toList());

  // ---- On/Off switch ----

  bool loadEnabled() => _prefs.getBool(_kEnabled) ?? false;
  Future<void> saveEnabled(bool value) => _prefs.setBool(_kEnabled, value);

  // ---- Saved devices ----

  List<SavedDevice> loadDevices() {
    final text = _prefs.getString(_kDevices);
    if (text == null) return [];
    try {
      final list = jsonDecode(text) as List;
      return list
          .map((item) => SavedDevice.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // If the stored text is damaged, start fresh instead of crashing.
      return [];
    }
  }

  /// Saves the devices and returns the JSON text (also sent to Android).
  Future<String> saveDevices(List<SavedDevice> devices) async {
    final text = encodeDevices(devices);
    await _prefs.setString(_kDevices, text);
    return text;
  }

  static String encodeDevices(List<SavedDevice> devices) =>
      jsonEncode(devices.map((d) => d.toJson()).toList());

  // ---- Have we already explained and asked for permissions? ----

  bool loadPermissionAsked() => _prefs.getBool(_kPermissionAsked) ?? false;
  Future<void> savePermissionAsked() => _prefs.setBool(_kPermissionAsked, true);

  // ---- Light / dark mode ----

  ThemeMode loadThemeMode() {
    switch (_prefs.getString(_kThemeMode)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(_kThemeMode, mode.name);
}
