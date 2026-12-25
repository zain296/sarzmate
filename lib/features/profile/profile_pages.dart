import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/features/auth/login_screen.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';

/// Shared frame: app bar + scrolling, centered content.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// A small label above a form field.
Widget _labeled(BuildContext context, String label, Widget field) {
  final text = Theme.of(context).textTheme;
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(label, style: text.bodySmall), const SizedBox(height: 6), field],
    ),
  );
}

void _saved(BuildContext context) {
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Saved (demo)')));
  Navigator.of(context).pop();
}

// ---------------------------------------------------------------------------

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _name = TextEditingController(text: 'Diya');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Page(
      title: 'Personal information',
      children: [
        _labeled(context, 'Full name', AuthField(controller: _name, hint: 'Full name')),
        // The username is shown but locked: it is set once and never edited.
        _labeled(
          context,
          'Username',
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Expanded(child: Text('@diya_mate', style: text.bodyMedium)),
                Icon(Icons.lock_outline, size: 16, color: text.bodySmall?.color),
              ],
            ),
          ),
        ),
        Text("Your username can't be changed once it is set.",
            style: text.bodySmall),
        const SizedBox(height: 14),
        _labeled(context, 'Player ID', const Text('SM-482917')),
        PrimaryButton(label: 'Save changes', onPressed: () => _saved(context)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class EmailScreen extends StatefulWidget {
  const EmailScreen({super.key});

  @override
  State<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends State<EmailScreen> {
  final _email = TextEditingController(text: 'diya@gmail.com');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Email address',
      children: [
        const Align(alignment: Alignment.centerLeft, child: PillChip('Verified')),
        const SizedBox(height: 14),
        _labeled(
          context,
          'Email',
          AuthField(
              controller: _email,
              hint: 'Email address',
              keyboardType: TextInputType.emailAddress),
        ),
        PrimaryButton(label: 'Save email', onPressed: () => _saved(context)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text('This removes your profile, rating and games. It cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      // Demo: just go back to Login.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Page(
      title: 'Privacy & security',
      children: [
        AppCard(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Change password (demo)'))),
          child: Row(
            children: [
              const IconBox(Icons.lock_outline, size: 36),
              const SizedBox(width: 12),
              Expanded(child: Text('Change password', style: text.titleMedium)),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Row(
            children: [
              const IconBox(Icons.link, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Connected account', style: text.titleMedium),
                    Text('Google · diya@gmail.com', style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => _confirmDelete(context),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete account'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: AppColors.lossRed,
            side: BorderSide(color: AppColors.lossRed.withValues(alpha: 0.5)),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  static const _languages = ['English', 'Español', 'Français', 'Deutsch'];
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return _Page(
      title: 'Language',
      children: [
        for (var i = 0; i < _languages.length; i++) ...[
          AppCard(
            onTap: () => setState(() => _selected = i),
            borderColor: i == _selected ? scheme.primary : null,
            borderWidth: i == _selected ? 1.5 : 1,
            child: Row(
              children: [
                Expanded(child: Text(_languages[i], style: text.titleMedium)),
                if (i == _selected) Icon(Icons.check_circle, color: scheme.primary),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Text('Demo: translations are added later.', style: text.bodySmall),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    ('Is SarzMate free?', 'Yes. Playing, puzzles and the clock are free.'),
    ('Can I play without internet?', 'Yes. Bots, practice, puzzles, the clock and LAN play work offline.'),
    ('How is my rating calculated?', 'Online games use a FIDE-style Elo formula. Bot and LAN games are not rated.'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final outline = Theme.of(context).colorScheme.outline;
    return _Page(
      title: 'Help & support',
      children: [
        for (final faq in _faqs) ...[
          AppCard(
            padding: EdgeInsets.zero,
            // Theme(...) hides ExpansionTile's default divider lines.
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(faq.$1, style: text.titleMedium),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedAlignment: Alignment.centerLeft,
                children: [Text(faq.$2, style: text.bodySmall)],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        AppCard(
          borderColor: outline,
          child: Row(
            children: [
              const IconBox(Icons.mail_outline, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Contact us', style: text.titleMedium),
                    Text('support@sarzmate.app (placeholder)', style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}