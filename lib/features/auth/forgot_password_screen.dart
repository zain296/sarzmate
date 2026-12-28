import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';
import 'package:sarzmate/main.dart' show isPasswordRecoveryActive;

enum _ResetStep { email, code, newPassword }

/// 3-step in-app password reset:
/// 1. Verify email exists in DB first (never waste emails on unregistered users).
/// 2. Verify OTP code sent to email right inside the app.
/// 3. Set and confirm the new password immediately.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _ResetStep _step = _ResetStep.email;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _recoveryStarted = false;
  bool _completed = false;
  String? _error;

  @override
  void dispose() {
    if (_recoveryStarted) {
      isPasswordRecoveryActive = false;
      // If user backed out after verifying OTP without saving a new password,
      // don't leave them silently authenticated.
      if (!_completed) {
        unawaited(authRepository.signOut());
      }
    }
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _checkAndSendCode() async {
    if (_loading) return;
    final err = validateEmail(_email.text);
    setState(() => _error = err);
    if (err != null) return;

    setState(() => _loading = true);
    try {
      final exists = await authRepository.isEmailRegistered(_email.text);
      if (!exists) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'No account is registered with this email.';
        });
        return;
      }

      await authRepository.sendPasswordResetOtp(_email.text);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = _ResetStep.code;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verification code sent to ${_email.text.trim()}')),
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _verifyCode() async {
    if (_loading) return;
    final code = _code.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the verification code from your email');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    // Prevent background signedIn listeners from navigating away before the
    // user finishes writing their new password.
    _recoveryStarted = true;
    isPasswordRecoveryActive = true;
    try {
      await authRepository.verifyPasswordResetOtp(
        email: _email.text,
        token: code,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _step = _ResetStep.newPassword;
        _error = null;
      });
    } on AuthFailure catch (e) {
      _recoveryStarted = false;
      isPasswordRecoveryActive = false;
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _savePassword() async {
    if (_loading) return;
    final pwErr = validatePassword(_password.text);
    final confirmErr = validateConfirm(_password.text, _confirm.text);
    final err = pwErr ?? confirmErr;
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await authRepository.updatePassword(_password.text);
      _completed = true;
      isPasswordRecoveryActive = false;
      AppUser? user;
      try {
        user = await authRepository.restoreSession();
      } catch (_) {
        user = null;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated! You are signed in.')),
      );
      final Widget next = (user != null && !user.usernameSet && !user.profileLoadFailed)
          ? const ChooseUsernameScreen()
          : const AppShell();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => next),
        (route) => false,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final stepNum = _step.index + 1;

    final (String title, String subtitle) = switch (_step) {
      _ResetStep.email => (
          'Reset your password',
          'We verify your account first, then send a one-time code.',
        ),
      _ResetStep.code => (
          'Enter verification code',
          'Check ${_email.text.trim()} and enter the code below.',
        ),
      _ResetStep.newPassword => (
          'Set new password',
          'Choose a new password for your SarzMate account.',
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
                Center(child: PillChip('STEP $stepNum OF 3')),
                const SizedBox(height: 12),
                Text(title,
                    textAlign: TextAlign.center, style: text.headlineLarge),
                const SizedBox(height: 8),
                Text(subtitle,
                    textAlign: TextAlign.center, style: text.bodySmall),
                const SizedBox(height: 24),
                if (_step == _ResetStep.email) ...[
                  AuthField(
                    controller: _email,
                    hint: 'Registered email address',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _checkAndSendCode(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                ] else if (_step == _ResetStep.code) ...[
                  AuthField(
                    controller: _code,
                    hint: 'Verification code',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _verifyCode(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _loading ? null : _checkAndSendCode,
                      child: const Text('Resend code'),
                    ),
                  ),
                ] else ...[
                  AuthField(
                    controller: _password,
                    hint: 'New password',
                    obscure: _hidePassword,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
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
                  const SizedBox(height: 12),
                  AuthField(
                    controller: _confirm,
                    hint: 'Confirm new password',
                    obscure: _hideConfirm,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _savePassword(),
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    suffix: IconButton(
                      icon: Icon(
                        _hideConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _hideConfirm = !_hideConfirm),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _error!,
                      style: text.bodySmall?.copyWith(color: scheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                PrimaryButton(
                  label: switch (_step) {
                    _ResetStep.email => 'Verify & send code',
                    _ResetStep.code => 'Verify code',
                    _ResetStep.newPassword => 'Update password',
                  },
                  loading: _loading,
                  onPressed: switch (_step) {
                    _ResetStep.email => _checkAndSendCode,
                    _ResetStep.code => _verifyCode,
                    _ResetStep.newPassword => _savePassword,
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
