import 'package:flutter/material.dart';
import 'app/shell/app_shell.dart';
import 'app/theme/app_theme.dart';
import 'app/theme/theme_controller.dart';
import 'features/auth/login_screen.dart';
void main() {
  runApp(const SarzMateApp());
}

class SarzMateApp extends StatelessWidget {
  const SarzMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'SarzMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: const LoginScreen(),
      ),
    );
  }
}