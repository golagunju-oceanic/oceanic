import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light or dark, kept on this phone. The app is light until someone chooses.
class AppThemeMode {
  AppThemeMode._();

  static final AppThemeMode instance = AppThemeMode._();
  static const _key = 'app_theme_mode';

  final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  /// True until a choice has been saved on this phone.
  bool needsChoice = true;

  /// Call once, before the first screen is drawn.
  Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved == null) return;

      needsChoice = false;
      mode.value = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      // The app still opens, in light mode.
    }
  }

  /// Shows a mode without saving it.
  void preview(ThemeMode value) => mode.value = value;

  Future<void> save(ThemeMode value) async {
    mode.value = value;
    needsChoice = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, value == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {
      // The choice still holds until the app is closed.
    }
  }
}
