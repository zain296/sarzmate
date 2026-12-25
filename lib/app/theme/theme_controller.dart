import 'package:material_ui/material_ui.dart';

/// Holds the current theme mode. Any screen can change it, and the app listens.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.dark);

  static void setDark(bool isDark) {
    mode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  }
}