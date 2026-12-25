import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/validators.dart';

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

  Future<void> _send() async {
    if (_loading) return;

    final error = validateEmail(_email.text);
    setState(() => _emailError = error);
    if (error != null) return;

    setState(() => _loading = true);
    try {
      await authRepository.sendPasswordReset(_email.text);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _sent = true;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _emailError = e.message;
      });
    }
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
                if (_sent) _buildSent(scheme, text) else _buildForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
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
        PrimaryButton(
          label: 'Send reset link',
          loading: _loading,
          onPressed: _send,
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
        PrimaryButton(
          label: 'Back to sign in',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}