import 'package:flutter/material.dart';
import '../../app/responsive/content_width.dart';
import '../../app/shell/app_shell.dart';
import 'auth_field.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  bool _agreed = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // Fake signup for Part 1: opens the app and clears the auth screens.
  void _createAccount() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppShell()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final eye = IconButton(
      icon: Icon(
        _hidePassword
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        size: 18,
      ),
      onPressed: () => setState(() => _hidePassword = !_hidePassword),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ContentWidth(
            maxWidth: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Back',
                  ),
                ),
                const SizedBox(height: 8),
                Text('JOIN SARZMATE',
                    textAlign: TextAlign.center, style: text.labelSmall),
                const SizedBox(height: 10),
                Text('Create your account',
                    textAlign: TextAlign.center, style: text.headlineLarge),
                const SizedBox(height: 10),
                Text(
                  'Track your rating, save your games and play online.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 28),
                AuthField(
                  controller: _name,
                  hint: 'Full name',
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                AuthField(
                  controller: _email,
                  hint: 'Email address',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                AuthField(
                  controller: _password,
                  hint: 'Password',
                  obscure: _hidePassword,
                  suffix: eye,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                AuthField(
                  controller: _confirm,
                  hint: 'Confirm password',
                  obscure: _hidePassword,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 12),

                // Terms checkbox
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _agreed = !_agreed),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _agreed,
                        activeColor: scheme.primary,
                        checkColor: scheme.onPrimary,
                        onChanged: (v) =>
                            setState(() => _agreed = v ?? false),
                      ),
                      Expanded(
                        child: Text(
                          'I agree to the Terms and Privacy Policy.',
                          style: text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                FilledButton(
                  // null onPressed = disabled until the box is ticked
                  onPressed: _agreed ? _createAccount : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text('Create account',
                      style: text.labelLarge
                          ?.copyWith(color: scheme.onPrimary)),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already have an account?', style: text.bodySmall),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text('Sign in',
                            style: text.labelMedium
                                ?.copyWith(color: scheme.primary)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}