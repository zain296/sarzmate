import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/sarz_logo.dart';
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
    // After 1.4 seconds go to Login. Later: skip it if a session exists.
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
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
            const SarzLogo(size: 96),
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