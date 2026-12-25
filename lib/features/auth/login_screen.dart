import 'package:material_ui/material_ui.dart';
import '../../app/responsive/content_width.dart';
import '../../app/widgets/sarz_logo.dart';
import 'package:sarzmate/features/auth/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ContentWidth(
            maxWidth: 420,
            child: Column(
              children: [
                // 1. Small wordmark row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SarzLogo(size: 28),
                    const SizedBox(width: 10),
                    Text.rich(
                      TextSpan(
                        text: 'Sarz',
                        children: [
                          TextSpan(
                            text: 'Mate',
                            style: TextStyle(color: scheme.primary),
                          ),
                        ],
                      ),
                      style: text.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // 2. Hero: glow, big logo, two floating tiles
                const _Hero(),
                const SizedBox(height: 20),

                // 3. Text block
                Text('WELCOME BACK', style: text.labelSmall),
                const SizedBox(height: 10),
                Text(
                  'Your next great move starts here.',
                  textAlign: TextAlign.center,
                  style: text.headlineLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  'Sign in to continue your games and rating journey.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 24),
                const LoginForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 190,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft glow: a radial gradient, which is much cheaper than a blur.
          Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  scheme.primary.withValues(alpha: 0.22),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          const SarzLogo(size: 96),
          const Positioned(
            left: 12,
            top: 34,
            child: _FloatingTile(
              icon: Icons.church_outlined, // placeholder for a bishop piece
              background: Colors.white,
              iconColor: Color(0xFF17201C),
              angle: -0.2,
            ),
          ),
          const Positioned(
            right: 12,
            bottom: 34,
            child: _FloatingTile(
              icon: Icons.castle, // placeholder for a rook piece
              background: Color(0xFFE49A45),
              iconColor: Color(0xFF10281F),
              angle: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingTile extends StatelessWidget {
  final IconData icon;
  final Color background;
  final Color iconColor;
  final double angle; // tilt in radians

  const _FloatingTile({
    required this.icon,
    required this.background,
    required this.iconColor,
    required this.angle,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }
}