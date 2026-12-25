import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/login_screen.dart';

/// Shown once after sign-up. The username is chosen here and then locked.
class ChooseUsernameScreen extends StatefulWidget {
  const ChooseUsernameScreen({super.key});

  @override
  State<ChooseUsernameScreen> createState() => _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends State<ChooseUsernameScreen> {
  final _name = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validate(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Choose a username';
    if (!RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch(v)) {
      return 'Use 3 to 20 letters, numbers or underscores';
    }
    return null;
  }

  Future<void> _save() async {
    if (_loading) return;

    final error = _validate(_name.text);
    setState(() => _error = error);
    if (error != null) return;

    setState(() => _loading = true);
    try {
      await authRepository.chooseUsername(_name.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AppShell()),
            (route) => false,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message; // for example: "That username is already taken."
      });
    }
  }

  /// A way out, so nobody is stuck on this screen.
  Future<void> _signOut() async {
    final navigator = Navigator.of(context);
    await authRepository.signOut();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: false, // the username step cannot be skipped with Back
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ContentWidth(
              maxWidth: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  const Center(child: IconBox(Icons.alternate_email, size: 64)),
                  const SizedBox(height: 24),
                  Text('ALMOST THERE',
                      textAlign: TextAlign.center, style: text.labelSmall),
                  const SizedBox(height: 10),
                  Text('Choose your username',
                      textAlign: TextAlign.center, style: text.headlineLarge),
                  const SizedBox(height: 10),
                  Text(
                    'This is how other players find you. '
                        'It cannot be changed later.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 28),
                  AuthField(
                    controller: _name,
                    hint: 'Username (letters, numbers, _)',
                    errorText: _error,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Continue',
                    icon: Icons.arrow_forward,
                    loading: _loading,
                    onPressed: _save,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _loading ? null : _signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}