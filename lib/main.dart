import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/app/theme/app_theme.dart';
import 'package:sarzmate/app/theme/theme_controller.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/app_settings.dart';
import 'package:sarzmate/core/local_store.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/data/models/puzzle_history.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/auth/reset_password_screen.dart';
import 'package:sarzmate/features/game/piece_image.dart';
import 'package:sarzmate/features/splash/splash_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Set true when a password-recovery deep link arrives so SplashScreen never
/// replaces ResetPasswordScreen with AppShell.
bool isPasswordRecoveryActive = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await LocalStore.init();
  ThemeController.load();
  AppSettings.load();
  MatchHistoryStore.load();
  ActiveGameStore.load();
  PuzzleHistory.load();
  FriendsStore.load();
  NotificationsStore.load();
  unawaited(precachePieceSvgs());

  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseKey,
    );
  }

  runApp(const SarzMateApp());
}

class SarzMateApp extends StatefulWidget {
  const SarzMateApp({super.key});

  @override
  State<SarzMateApp> createState() => _SarzMateAppState();
}

class _SarzMateAppState extends State<SarzMateApp> {
  StreamSubscription<bool>? _recoverySub;

  @override
  void initState() {
    super.initState();
    if (AppConfig.isConfigured) {
      unawaited(FriendsStore.syncIncomingRequests());
      unawaited(OnlineGameRepository().syncMyTurnNotifications());
      _recoverySub = authRepository.passwordRecoveryEvents.listen((_) {
        isPasswordRecoveryActive = true;
        appNavigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
          (route) => false,
        );
      });
    }
  }

  @override
  void dispose() {
    _recoverySub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole app only when the theme mode changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        navigatorKey: appNavigatorKey,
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
