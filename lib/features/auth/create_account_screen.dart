import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';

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
  bool _loading = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (_loading) return;

    final nameError = validateName(_name.text);
    final emailError = validateEmail(_email.text);
    final passwordError = validatePassword(_password.text);
    final confirmError = validateConfirm(_password.text, _confirm.text);
    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _formError = null;
    });
    if (nameError != null ||
        emailError != null ||
        passwordError != null ||
        confirmError != null) {
      return;
    }

    setState(() => _loading = true);
    try {
      final user = await authRepository.signUp(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;

      if (user == null) {
        // "Confirm email" is on in Supabase: they must open the email first.
        setState(() => _loading = false);
        await _showCheckEmail();
        return;
      }

      // New accounts always choose a username next.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ChooseUsernameScreen()),
            (route) => false,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  Future<void> _showCheckEmail() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Check your email'),
        content: Text(
            'We sent a confirmation link to ${_email.text.trim()}. '
                'Open it, then sign in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop(); // back to the sign-in screen
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final eye = IconButton(
      tooltip: _hidePassword ? 'Show password' : 'Hide password',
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
                  errorText: _nameError,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 12),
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
                  suffix: eye,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),
                const SizedBox(height: 12),
                AuthField(
                  controller: _confirm,
                  hint: 'Confirm password',
                  errorText: _confirmError,
                  obscure: _hidePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (_agreed) _createAccount();
                  },
                  onChanged: (_) {
                    if (_confirmError != null) {
                      setState(() => _confirmError = null);
                    }
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _agreed = !_agreed),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _agreed,
                        activeColor: scheme.primary,
                        checkColor: scheme.onPrimary,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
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

                // Whole-form error (for example: email already used)
                if (_formError != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: scheme.error.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            size: 16, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_formError!,
                              style: text.bodySmall
                                  ?.copyWith(color: scheme.error)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Create account',
                  loading: _loading,
                  // Disabled until the box is ticked.
                  onPressed: _agreed ? _createAccount : null,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already have an account?', style: text.bodySmall),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Sign in'),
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