import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';

enum _SignupStep { details, verifyEmail, setPassword }

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  StreamSubscription<bool>? _authSub;
  _SignupStep _step = _SignupStep.details;
  bool _hidePassword = true;
  bool _agreed = false;
  bool _loading = false;
  String? _nameError;
  String? _emailError;
  String? _otpError;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void initState() {
    super.initState();
    if (AppConfig.isConfigured) {
      _authSub = authRepository.signedInEvents.listen((_) {
        if (!mounted || _step != _SignupStep.verifyEmail) return;
        setState(() {
          _loading = false;
          _otpError = null;
          _formError = null;
          _step = _SignupStep.setPassword;
        });
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _name.dispose();
    _email.dispose();
    _otp.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendVerificationCode() async {
    if (_loading) return;

    final nameError = validateName(_name.text);
    final emailError = validateEmail(_email.text);
    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _formError = null;
    });
    if (nameError != null || emailError != null) return;

    setState(() => _loading = true);
    try {
      await authRepository.sendEmailOtp(_email.text);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = _SignupStep.verifyEmail;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification code sent to ${_email.text.trim()}'),
        ),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  Future<void> _verifyEmailCode() async {
    if (_loading) return;

    final code = _otp.text.trim();
    if (code.length < 6) {
      setState(() => _otpError = 'Enter the 6-digit code from your email');
      return;
    }

    setState(() {
      _loading = true;
      _otpError = null;
      _formError = null;
    });

    try {
      await authRepository.verifyEmailOtp(
        email: _email.text,
        token: code,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = _SignupStep.setPassword;
      });
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  Future<void> _completePasswordSetup() async {
    if (_loading) return;

    final passwordError = validatePassword(_password.text);
    final confirmError = validateConfirm(_password.text, _confirm.text);
    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
      _formError = null;
    });
    if (passwordError != null || confirmError != null) return;

    setState(() => _loading = true);
    try {
      final user = await authRepository.completeSignupPassword(
        fullName: _name.text,
        password: _password.text,
      );
      if (!mounted) return;

      final Widget next =
          user.usernameSet ? const AppShell() : const ChooseUsernameScreen();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => next),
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

    final (stepTitle, stepSubtitle) = switch (_step) {
      _SignupStep.details => (
          'Create your account',
          'Enter your name and email. We will verify your email right here.',
        ),
      _SignupStep.verifyEmail => (
          'Verify your email',
          'Enter the 6-digit code sent to ${_email.text.trim()}.',
        ),
      _SignupStep.setPassword => (
          'Set up your password',
          'Email verified! Choose a password for future sign-ins.',
        ),
    };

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
                Text(stepTitle,
                    textAlign: TextAlign.center, style: text.headlineLarge),
                const SizedBox(height: 10),
                Text(
                  stepSubtitle,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _StepBar(active: true),
                    const SizedBox(width: 6),
                    _StepBar(active: _step != _SignupStep.details),
                    const SizedBox(width: 6),
                    _StepBar(active: _step == _SignupStep.setPassword),
                  ],
                ),
                const SizedBox(height: 24),
                if (_step == _SignupStep.details) ...[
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
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (_agreed) _sendVerificationCode();
                    },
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
                            'I agree to the Terms and Privacy Policy',
                            style: text.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (_step == _SignupStep.verifyEmail) ...[
                  AuthField(
                    controller: _otp,
                    hint: '6-digit verification code',
                    errorText: _otpError,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _verifyEmailCode(),
                    onChanged: (_) {
                      if (_otpError != null || _formError != null) {
                        setState(() {
                          _otpError = null;
                          _formError = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() {
                                  _step = _SignupStep.details;
                                  _otp.clear();
                                  _otpError = null;
                                  _formError = null;
                                }),
                        child: const Text('Change email'),
                      ),
                      TextButton(
                        onPressed: _loading ? null : _sendVerificationCode,
                        child: const Text('Resend code'),
                      ),
                    ],
                  ),
                ] else ...[
                  AuthField(
                    controller: _password,
                    hint: 'Create password',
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
                    onSubmitted: (_) => _completePasswordSetup(),
                    onChanged: (_) {
                      if (_confirmError != null) {
                        setState(() => _confirmError = null);
                      }
                    },
                  ),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: scheme.error.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            size: 16, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_formError!,
                              style:
                                  text.bodySmall?.copyWith(color: scheme.error)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_step == _SignupStep.details)
                  PrimaryButton(
                    label: 'Verify email',
                    icon: Icons.arrow_forward,
                    loading: _loading,
                    onPressed: _agreed ? _sendVerificationCode : null,
                  )
                else if (_step == _SignupStep.verifyEmail)
                  PrimaryButton(
                    label: 'Verify code',
                    icon: Icons.check,
                    loading: _loading,
                    onPressed: _verifyEmailCode,
                  )
                else
                  PrimaryButton(
                    label: 'Create account',
                    icon: Icons.arrow_forward,
                    loading: _loading,
                    onPressed: _completePasswordSetup,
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

class _StepBar extends StatelessWidget {
  const _StepBar({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: active ? scheme.primary : scheme.outline,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
