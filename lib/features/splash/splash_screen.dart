import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/theme/app_theme.dart';
import 'package:sarzmate/app/widgets/sarz_logo.dart';
import 'package:sarzmate/core/notification_permission.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/login_screen.dart';
import 'package:sarzmate/features/auth/reset_password_screen.dart';
import 'package:sarzmate/features/game/piece_image.dart';
import 'package:sarzmate/main.dart' show isPasswordRecoveryActive;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _status = 'Preparing board…';

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Show splash for at least 2.6 s while preloading SVG pieces, restoring
  /// the session, requesting notification permission, and warming up sync data
  /// so the main app opens smoothly with minimal lag.
  Future<void> _start() async {
    final minimumTime = Future.delayed(const Duration(milliseconds: 2600));

    // Preload all SVG chess pieces so the first board opens instantaneously.
    final preloadPieces = precachePieceSvgs().catchError((_) {});

    AppUser? user;
    try {
      user = await authRepository.restoreSession();
    } catch (_) {
      user = null;
    }

    if (mounted) setState(() => _status = 'Loading your games…');

    // Warm up notifications & friend requests with a short timeout so offline
    // startup never stalls.
    await Future.wait([
      preloadPieces,
      if (user != null)
        FriendsStore.syncIncomingRequests()
            .timeout(const Duration(seconds: 2), onTimeout: () {}),
      if (user != null)
        OnlineGameRepository()
            .syncMyTurnNotifications()
            .timeout(const Duration(seconds: 2), onTimeout: () {}),
      minimumTime,
    ]);

    await NotificationPermission.requestOnce();
    if (!mounted) return;

    // Never overwrite the password-recovery screen if opened via email link.
    if (isPasswordRecoveryActive) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
        (route) => false,
      );
      return;
    }

    final Widget next = user == null
        ? const LoginScreen()
        : (user.usernameSet || user.profileLoadFailed
            ? const AppShell()
            : const ChooseUsernameScreen());

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.gamePanel,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The background is dark green in both themes, so always use the
            // dark-theme logo here (in light mode it would be hard to see).
            Theme(
              data: AppTheme.dark,
              child: const SarzLogo(size: 96),
            ),
            const SizedBox(height: 20),
            Text('SarzMate',
                style: text.headlineLarge?.copyWith(color: Colors.white)),
            const SizedBox(height: 24),
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white54),
            ),
            const SizedBox(height: 12),
            Text(
              _status,
              style: text.bodySmall?.copyWith(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}