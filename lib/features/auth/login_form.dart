import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/create_account_screen.dart';
import 'package:sarzmate/features/auth/forgot_password_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;
  String? _emailError;
  String? _passwordError;
  String? _formError; // problem with the whole sign-in, not one field

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Open the app. A user who has not chosen a username yet goes there first.
  void _openApp(AppUser? user) {
    final Widget next = (user != null && !user.usernameSet)
        ? const ChooseUsernameScreen()
        : const AppShell();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  Future<void> _signIn() async {
    if (_loading) return;

    final emailError = validateEmail(_email.text);
    final passwordError = validatePassword(_password.text);
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      _formError = null;
    });
    if (emailError != null || passwordError != null) return;

    setState(() => _loading = true);
    try {
      final user = await authRepository.signIn(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return; // the screen may have closed while we waited
      _openApp(user);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  void _guest() {
    CurrentUser.user.value = null; // guest: no account
    _openApp(null);
  }

  void _google() {
    // Real Google sign-in is the next step (it needs Google Cloud setup).
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google sign-in is coming in the next step.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: _loading ? null : _google,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            side: BorderSide(color: scheme.outline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('G',
                  style: text.titleLarge?.copyWith(
                    color: const Color(0xFF4285F4),
                    fontWeight: FontWeight.w800,
                  )),
              const SizedBox(width: 10),
              Text('Continue with Google',
                  style: text.labelLarge?.copyWith(color: scheme.onSurface)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: Divider(color: scheme.outline)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('or continue with email', style: text.bodySmall),
            ),
            Expanded(child: Divider(color: scheme.outline)),
          ],
        ),
        const SizedBox(height: 18),
        AuthField(
          controller: _email,
          hint: 'Email address',
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_emailError != null || _formError != null) {
              setState(() {
                _emailError = null;
                _formError = null;
              });
            }
          },
        ),
        const SizedBox(height: 12),
        AuthField(
          controller: _password,
          hint: 'Password',
          errorText: _passwordError,
          obscure: _hidePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _signIn(),
          onChanged: (_) {
            if (_passwordError != null || _formError != null) {
              setState(() {
                _passwordError = null;
                _formError = null;
              });
            }
          },
          suffix: IconButton(
            tooltip: _hidePassword ? 'Show password' : 'Hide password',
            icon: Icon(
              _hidePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 18,
            ),
            onPressed: () => setState(() => _hidePassword = !_hidePassword),
          ),
        ),

        // Whole-form error banner
        if (_formError != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 16, color: scheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_formError!,
                      style: text.bodySmall?.copyWith(color: scheme.error)),
                ),
              ],
            ),
          ),
        ],

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
            ),
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 4),

        PrimaryButton(
          label: 'Sign in',
          icon: Icons.arrow_forward,
          loading: _loading,
          onPressed: _signIn, // _signIn ignores taps while loading
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('New to SarzMate?', style: text.bodySmall),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateAccountScreen()),
              ),
              child: const Text('Create account'),
            ),
          ],
        ),

        // Guest entry: works with no internet
        TextButton(
          onPressed: _loading ? null : _guest,
          child: Text('Continue without account',
              style: text.labelLarge?.copyWith(color: scheme.onSurface)),
        ),
        Text(
          'Guest mode works offline. Online play and rating need an account.',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        Text(
          'By continuing, you agree to our Terms and Privacy Policy.',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
      ],
    );
  }
}