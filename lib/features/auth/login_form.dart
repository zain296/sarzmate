import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/create_account_screen.dart';
import 'package:sarzmate/features/auth/forgot_password_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';
import 'package:sarzmate/main.dart' show isPasswordRecoveryActive;

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();

  StreamSubscription<bool>? _authSub;
  bool _useOtpLogin = false;
  bool _otpSent = false;
  bool _hidePassword = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _navigating = false;
  String? _emailError;
  String? _passwordError;
  String? _otpError;
  String? _formError;

  @override
  void initState() {
    super.initState();
    if (AppConfig.isConfigured) {
      _authSub = authRepository.signedInEvents.listen((_) async {
        // Ignore signedIn events when a pushed screen (e.g. CreateAccount or
        // ForgotPassword) is on top, or when we are already navigating.
        if (!mounted ||
            _loading ||
            _navigating ||
            isPasswordRecoveryActive ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        try {
          final user = await authRepository.restoreSession();
          if (!mounted ||
              user == null ||
              _navigating ||
              isPasswordRecoveryActive ||
              ModalRoute.of(context)?.isCurrent != true) {
            return;
          }
          _openApp(user);
        } catch (_) {
          // Ignore transient errors while session settles.
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _email.dispose();
    _password.dispose();
    _otp.dispose();
    super.dispose();
  }

  /// Open the app. A user who has not chosen a username yet goes there first.
  void _openApp(AppUser? user) {
    if (_navigating || !mounted) return;
    _navigating = true;
    final Widget next = (user != null && !user.usernameSet && !user.profileLoadFailed)
        ? const ChooseUsernameScreen()
        : const AppShell();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => next),
    );
  }

  Future<void> _signInWithPassword() async {
    if (_loading || _googleLoading) return;

    final emailError = validateEmailOrUsername(_email.text);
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
      if (!mounted) return;
      _openApp(user);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  Future<void> _sendOtp() async {
    if (_loading || _googleLoading) return;

    final emailError = validateEmail(_email.text);
    setState(() {
      _emailError = emailError;
      _otpError = null;
      _formError = null;
    });
    if (emailError != null) return;

    setState(() => _loading = true);
    try {
      await authRepository.sendEmailOtp(_email.text);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _otpSent = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verification code sent to ${_email.text.trim()}')),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _formError = e.message;
      });
    }
  }

  Future<void> _verifyOtp() async {
    if (_loading || _googleLoading) return;

    final code = _otp.text.trim();
    if (code.length < 6) {
      setState(() => _otpError = 'Enter the code from your email');
      return;
    }

    setState(() {
      _loading = true;
      _otpError = null;
      _formError = null;
    });

    try {
      final user = await authRepository.verifyEmailOtp(
        email: _email.text,
        token: code,
      );
      if (!mounted) return;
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
    CurrentUser.user.value = null;
    _openApp(null);
  }

  Future<void> _google() async {
    if (_loading || _googleLoading) return;
    setState(() {
      _googleLoading = true;
      _formError = null;
    });
    try {
      await authRepository.signInWithGoogle();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } finally {
      if (mounted) {
        setState(() => _googleLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final busy = _loading || _googleLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: busy ? null : _google,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            side: BorderSide(color: scheme.outline),
          ),
          child: _googleLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Row(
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
              child: Text(
                _useOtpLogin
                    ? 'or sign in with email'
                    : 'or sign in with email / username',
                style: text.bodySmall,
              ),
            ),
            Expanded(child: Divider(color: scheme.outline)),
          ],
        ),
        const SizedBox(height: 18),
        AuthField(
          controller: _email,
          hint: _useOtpLogin ? 'Email address' : 'Email or username',
          errorText: _emailError,
          keyboardType:
              _useOtpLogin ? TextInputType.emailAddress : TextInputType.text,
          textInputAction:
              (!_useOtpLogin || _otpSent) ? TextInputAction.next : TextInputAction.done,
          onSubmitted: (_) {
            if (_useOtpLogin && !_otpSent) _sendOtp();
          },
          onChanged: (_) {
            if (_emailError != null || _formError != null || _otpSent) {
              setState(() {
                _emailError = null;
                _formError = null;
                if (_otpSent) {
                  _otpSent = false;
                  _otp.clear();
                }
              });
            }
          },
        ),
        if (!_useOtpLogin) ...[
          const SizedBox(height: 12),
          AuthField(
            controller: _password,
            hint: 'Password',
            errorText: _passwordError,
            obscure: _hidePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _signInWithPassword(),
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
        ] else if (_otpSent) ...[
          const SizedBox(height: 12),
          AuthField(
            controller: _otp,
            hint: 'Verification code',
            errorText: _otpError,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verifyOtp(),
            onChanged: (_) {
              if (_otpError != null || _formError != null) {
                setState(() {
                  _otpError = null;
                  _formError = null;
                });
              }
            },
          ),
        ],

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

        if (!_useOtpLogin)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
              ),
              child: const Text('Forgot password?'),
            ),
          )
        else if (_otpSent)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : _sendOtp,
              child: const Text('Resend code'),
            ),
          )
        else
          const SizedBox(height: 12),

        PrimaryButton(
          label: !_useOtpLogin
              ? 'Sign in'
              : (_otpSent ? 'Verify & sign in' : 'Send code'),
          icon: Icons.arrow_forward,
          loading: _loading,
          onPressed: !_useOtpLogin
              ? _signInWithPassword
              : (_otpSent ? _verifyOtp : _sendOtp),
        ),
        const SizedBox(height: 8),

        TextButton(
          onPressed: busy
              ? null
              : () => setState(() {
                    _useOtpLogin = !_useOtpLogin;
                    _otpSent = false;
                    _formError = null;
                    _passwordError = null;
                    _otpError = null;
                  }),
          child: Text(_useOtpLogin
              ? 'Sign in with email & password'
              : 'Sign in with one-time email code'),
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('New to SarzMate?', style: text.bodySmall),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateAccountScreen()),
              ),
              child: const Text('Sign up'),
            ),
          ],
        ),

        // Guest entry: works with no internet
        TextButton(
          onPressed: busy ? null : _guest,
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
