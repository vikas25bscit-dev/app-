import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ThemeModeRepository {
  Future<ThemeMode> load();

  Future<void> save(ThemeMode mode);
}

class SharedPreferencesThemeModeRepository implements ThemeModeRepository {
  SharedPreferencesThemeModeRepository(this._preferences);

  static const _storageKey = 'appearance.theme_mode';

  final SharedPreferencesAsync _preferences;

  @override
  Future<ThemeMode> load() async {
    final savedName = await _preferences.getString(_storageKey);
    for (final mode in ThemeMode.values) {
      if (mode.name == savedName) return mode;
    }
    return ThemeMode.system;
  }

  @override
  Future<void> save(ThemeMode mode) {
    return _preferences.setString(_storageKey, mode.name);
  }
}
