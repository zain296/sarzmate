import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/theme/app_theme.dart';
import 'package:sarzmate/app/widgets/sarz_logo.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Show the logo for at least 1.4 s, and meanwhile check for a saved login.
  Future<void> _start() async {
    final minimumTime = Future.delayed(const Duration(milliseconds: 1400));

    AppUser? user;
    try {
      user = await authRepository.restoreSession();
    } catch (_) {
      user = null; // anything unexpected: just show the login screen
    }
    await minimumTime;
    if (!mounted) return;

    final Widget next = user == null
        ? const LoginScreen()
        : (user.usernameSet ? const AppShell() : const ChooseUsernameScreen());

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
          ],
        ),
      ),
    );
  }
}