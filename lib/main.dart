import 'package:flutter/material.dart';
import 'app/theme/app_theme.dart';
import 'dev/responsive_preview.dart';
void main() {
  runApp(const SarzMateApp());
}

class SarzMateApp extends StatefulWidget {
  const SarzMateApp({super.key});

  @override
  State<SarzMateApp> createState() => _SarzMateAppState();
}

class _SarzMateAppState extends State<SarzMateApp> {
  ThemeMode _mode = ThemeMode.light;

  void _toggle(bool isDark) {
    setState(() => _mode = isDark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SarzMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _mode,
      home: ResponsivePreview(
        isDark: _mode == ThemeMode.dark,
        onToggle: _toggle,
      ),
    );
  }
}

class TypePreview extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onToggle;

  const TypePreview({super.key, required this.isDark, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Type preview')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            value: isDark,
            onChanged: onToggle,
          ),
          const SizedBox(height: 8),
          _Sample('headlineLarge: login hero', 'Your next great move starts here.', text.headlineLarge),
          _Sample('headlineMedium: screen title', 'Ready for your next move, Diya?', text.headlineMedium),
          _Sample('headlineSmall: stat number', '1,248', text.headlineSmall),
          _Sample('titleLarge: card title', 'Start a new game', text.titleLarge),
          _Sample('titleMedium: list title', 'Play online', text.titleMedium),
          _Sample('bodyMedium: body', 'Sign in to continue your games and rating journey.', text.bodyMedium),
          _Sample('bodySmall: caption (muted)', 'Find a rated opponent', text.bodySmall),
          _Sample('labelLarge: button', 'Continue with Google', text.labelLarge),
          _Sample('labelMedium: chip', '312 online', text.labelMedium),
          _Sample('labelSmall: overline (muted)', 'QUICK PLAY', text.labelSmall),
          _Sample('displayLarge: clock digits', '05:00', text.displayLarge),
        ],
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  final String label;
  final String text;
  final TextStyle? style;

  const _Sample(this.label, this.text, this.style);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(text, style: style),
        ],
      ),
    );
  }
}