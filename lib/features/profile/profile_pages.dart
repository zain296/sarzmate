import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/login_screen.dart';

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
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 6),
        field,
      ],
    ),
  );
}

// ---------------------------------------------------------------------------

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  late final TextEditingController _name;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: CurrentUser.value?.fullName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final trimmed = _name.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Enter your name');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await authRepository.updateFullName(trimmed);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.of(context).pop();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = CurrentUser.value;
    final username = user?.username ?? 'player';

    return _Page(
      title: 'Personal information',
      children: [
        _labeled(
          context,
          'Full name',
          AuthField(
            controller: _name,
            hint: 'Full name',
            errorText: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ),
        // The username is shown but locked: it is set once and never edited.
        _labeled(
          context,
          'Username',
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Expanded(child: Text('@$username', style: text.bodyMedium)),
                Icon(Icons.lock_outline, size: 16, color: text.bodySmall?.color),
              ],
            ),
          ),
        ),
        Text(
          "Your username can't be changed once it is set.",
          style: text.bodySmall,
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Save changes',
          loading: _saving,
          onPressed: _save,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class EmailScreen extends StatelessWidget {
  const EmailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final email = CurrentUser.value?.email ?? '';

    return _Page(
      title: 'Email address',
      children: [
        const Align(alignment: Alignment.centerLeft, child: PillChip('Verified')),
        const SizedBox(height: 14),
        _labeled(
          context,
          'Email',
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    email.isNotEmpty ? email : 'Not available',
                    style: text.bodyMedium,
                  ),
                ),
                Icon(Icons.lock_outline, size: 16, color: text.bodySmall?.color),
              ],
            ),
          ),
        ),
        Text(
          'Your email is managed by your sign-in provider.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool _sendingReset = false;

  Future<void> _sendPasswordReset() async {
    final email = CurrentUser.value?.email ?? '';
    if (email.isEmpty || _sendingReset) return;

    setState(() => _sendingReset = true);
    try {
      await authRepository.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  Future<void> _confirmSignOutAndDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign out & clear session?'),
        content: const Text(
          'To permanently delete your account data, contact support@sarzmate.app. '
          'Continuing here will sign you out of this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await authRepository.signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final email = CurrentUser.value?.email ?? 'Not signed in';

    return _Page(
      title: 'Privacy & security',
      children: [
        AppCard(
          onTap: _sendingReset ? null : _sendPasswordReset,
          child: Row(
            children: [
              const IconBox(Icons.lock_outline, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reset password', style: text.titleMedium),
                    Text(
                      _sendingReset
                          ? 'Sending reset link...'
                          : 'Send a password reset email',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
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
                    Text('Signed-in account', style: text.titleMedium),
                    Text(email, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => _confirmSignOutAndDelete(context),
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
                if (i == _selected)
                  Icon(Icons.check_circle, color: scheme.primary),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Text(
          'English is currently active. Additional translations coming soon.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    ('Is SarzMate free?', 'Yes. Playing, puzzles and the clock are free.'),
    (
      'Can I play without internet?',
      'Yes. Bots, practice, puzzles, the clock and LAN play work offline.'
    ),
    (
      'How is my rating calculated?',
      'Online games use a FIDE-style Elo formula. Bot and LAN games are not rated.'
    ),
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
                    Text('support@sarzmate.app', style: text.bodySmall),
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

// ---------------------------------------------------------------------------

class AboutDeveloperScreen extends StatelessWidget {
  const AboutDeveloperScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Page(
      title: 'About developer',
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.gamePanel,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const InitialsBadge(
                'Zain Tariq',
                size: 76,
                background: AppColors.gameCard,
                foreground: Colors.white,
              ),
              const SizedBox(height: 12),
              Text(
                'Zain Tariq',
                style: text.headlineMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                'Creator of SarzMate',
                style: text.bodySmall?.copyWith(color: AppColors.darkPrimary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('EDUCATION', style: text.labelSmall),
              const SizedBox(height: 6),
              Text(
                'Student at COMSATS University Sahiwal',
                style: text.titleMedium,
              ),
              const SizedBox(height: 14),
              Text('ABOUT', style: text.labelSmall),
              const SizedBox(height: 6),
              Text(
                'Passionate about chess, mobile engineering, and building fast, '
                'distraction-free experiences for players to learn tactics and '
                'compete cleanly.',
                style: text.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
