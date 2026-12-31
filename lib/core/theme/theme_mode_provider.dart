import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme_mode_repository.dart';

final themeModeRepositoryProvider = Provider<ThemeModeRepository>(
  (ref) => SharedPreferencesThemeModeRepository(SharedPreferencesAsync()),
);

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() {
    return ref.watch(themeModeRepositoryProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final previousState = state;
    state = AsyncData(mode);
    try {
      await ref.read(themeModeRepositoryProvider).save(mode);
    } catch (_) {
      state = previousState;
      rethrow;
    }
  }
}
