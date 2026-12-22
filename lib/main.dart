import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/app/theme/app_theme.dart';
import 'package:sarzmate/app/theme/theme_controller.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to Supabase once, before the first screen. The saved login
  // (session) is read from the phone here, so it works without internet.
  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseKey,
    );
  }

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
        home: AppConfig.isConfigured
            ? const SplashScreen()
            : const _SetupNeededScreen(),
      ),
    );
  }
}

/// Shown when the app was started without the Supabase keys.
class _SetupNeededScreen extends StatelessWidget {
  const _SetupNeededScreen();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.key_off_outlined, size: 40),
                const SizedBox(height: 16),
                Text('Backend keys missing', style: text.headlineMedium),
                const SizedBox(height: 10),
                Text(
                  'Start the app with your Supabase keys:\n\n'
                      'flutter run --dart-define-from-file=env.json',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}