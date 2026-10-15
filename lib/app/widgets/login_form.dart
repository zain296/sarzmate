import 'package:flutter/material.dart';
import '../../../app/shell/app_shell.dart';
import 'create_account_screen.dart';


class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // Fake sign-in for Part 1: any input opens the app.
  void _signIn() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AppShell()),
    );
  }

  void _openCreateAccount() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateAccountScreen()),
    );
  }

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    final scheme = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall?.color;
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: muted, fontSize: 12),
      filled: true,
      fillColor: scheme.surface,
      suffixIcon: suffix,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(scheme.outline),
      focusedBorder: border(scheme.primary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Google button (fake for now)
        OutlinedButton(
          onPressed: _signIn,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            side: BorderSide(color: scheme.outline),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Placeholder for the Google "G" logo.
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

        // Divider with text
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

        // Email
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          style: text.bodyMedium,
          decoration: _decoration('Email address'),
        ),
        const SizedBox(height: 12),

        // Password with show/hide eye
        TextField(
          controller: _password,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _signIn(),
          style: text.bodyMedium,
          decoration: _decoration(
            'Password',
            suffix: IconButton(
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
              onPressed: () =>
                  setState(() => _hidePassword = !_hidePassword),
            ),
          ),
        ),

        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {}, // Forgot password screen comes later
            child: Text('Forgot password?',
                style: text.labelMedium?.copyWith(color: scheme.primary)),
          ),
        ),
        const SizedBox(height: 4),

        // Sign in
        FilledButton(
          onPressed: _signIn,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Sign in',
                  style: text.labelLarge?.copyWith(color: scheme.onPrimary)),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 16, color: scheme.onPrimary),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Signup link
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('New to SarzMate?', style: text.bodySmall),
            GestureDetector(
              onTap: _openCreateAccount,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text('Create account',
                    style: text.labelMedium?.copyWith(color: scheme.primary)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'By continuing, you agree to our Terms and Privacy Policy.',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(fontSize: 9),
        ),
      ],
    );
  }
}