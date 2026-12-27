import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/core/local_store.dart';

/// Holds the current theme mode and persists it locally.
class ThemeController {
  ThemeController._();

  static const _key = 'settings_dark_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.dark);

  static void load() {
    final dark = LocalStore.getBool(_key);
    if (dark != null) {
      mode.value = dark ? ThemeMode.dark : ThemeMode.light;
    }
  }

  static void setDark(bool isDark) {
    mode.value = isDark ? ThemeMode.dark : ThemeMode.light;
    LocalStore.setBool(_key, isDark);
  }
}
