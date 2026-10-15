import 'package:flutter/material.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'validators.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;
  String? _emailError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  // Fake for Part 1: waits a moment, then shows the confirmation.
  Future<void> _send() async {
    if (_loading) return;

    final error = validateEmail(_email.text);
    setState(() => _emailError = error);
    if (error != null) return;

    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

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
                Text('ACCOUNT HELP',
                    textAlign: TextAlign.center, style: text.labelSmall),
                const SizedBox(height: 10),
                Text('Reset your password',
                    textAlign: TextAlign.center, style: text.headlineLarge),
                const SizedBox(height: 10),
                Text(
                  _sent
                      ? 'Check your inbox.'
                      : "Enter your email and we'll send you a reset link.",
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 28),
                if (_sent) _buildSent(scheme, text) else _buildForm(scheme, text),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(ColorScheme scheme, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthField(
          controller: _email,
          hint: 'Email address',
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _send(),
          onChanged: (_) {
            if (_emailError != null) setState(() => _emailError = null);
          },
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _send,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _loading
              ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: scheme.onPrimary,
            ),
          )
              : Text('Send reset link',
              style: text.labelLarge?.copyWith(color: scheme.onPrimary)),
        ),
      ],
    );
  }

  Widget _buildSent(ColorScheme scheme, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outline),
          ),
          child: Column(
            children: [
              Icon(Icons.mark_email_read_outlined,
                  size: 32, color: scheme.primary),
              const SizedBox(height: 12),
              Text('Reset link sent', style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                'If an account exists for ${_email.text.trim()}, '
                    'a reset link is on its way.',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text('Back to sign in',
              style: text.labelLarge?.copyWith(color: scheme.onPrimary)),
        ),
      ],
    );
  }
}