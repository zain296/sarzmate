import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_theme.dart';
import 'package:sarzmate/app/theme/theme_controller.dart';
import 'package:sarzmate/features/splash/splash_screen.dart';

void main() {
  runApp(const SarzMateApp());
}

class SarzMateApp extends StatelessWidget {
  const SarzMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole app only when the theme mode changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'SarzMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: const SplashScreen(),
      ),
    );
  }
}