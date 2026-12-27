import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/shell/app_shell.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/features/auth/choose_username_screen.dart';
import 'package:sarzmate/features/auth/login_screen.dart';
import 'package:sarzmate/features/auth/validators.dart';
import 'package:sarzmate/main.dart' show isPasswordRecoveryActive;

/// Shown when the user opens a Supabase password-recovery deep link.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _loading = false;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_loading) return;

    final pwErr = validatePassword(_password.text);
    final confirmErr = validateConfirm(_password.text, _confirm.text);
    setState(() {
      _passwordError = pwErr;
      _confirmError = confirmErr;
      _formError = null;
    });
    if (pwErr != null || confirmErr != null) return;

    setState(() => _loading = true);
    try {
      await authRepository.updatePassword(_password.text);
      isPasswordRecoveryActive = false;
      if (!mounted) return;
      AppUser? user;
      try {
        user = await authRepository.restoreSession();
      } catch (_) {
        user = null;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully.')),
      );
      final Widget next = user == null
          ? const LoginScreen()
          : (user.usernameSet || user.profileLoadFailed
              ? const AppShell()
              : const ChooseUsernameScreen());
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
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Set new password'),
        ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ContentWidth(
            maxWidth: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: IconBox(Icons.lock_reset_outlined, size: 64)),
                const SizedBox(height: 20),
                Text('ACCOUNT SECURITY',
                    textAlign: TextAlign.center, style: text.labelSmall),
                const SizedBox(height: 8),
                Text('Create a new password',
                    textAlign: TextAlign.center, style: text.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Choose a strong password you have not used before.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 24),
                AuthField(
                  controller: _password,
                  hint: 'New password',
                  errorText: _passwordError,
                  obscure: _hidePassword,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_passwordError != null || _formError != null) {
                      setState(() {
                        _passwordError = null;
                        _formError = null;
                      });
                    }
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
                  errorText: _confirmError,
                  obscure: _hideConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  onChanged: (_) {
                    if (_confirmError != null || _formError != null) {
                      setState(() {
                        _confirmError = null;
                        _formError = null;
                      });
                    }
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
                if (_formError != null) ...[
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
                      _formError!,
                      style: text.bodySmall?.copyWith(color: scheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Update password',
                  loading: _loading,
                  onPressed: _save,
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () {
                          isPasswordRecoveryActive = false;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        },
                  child: const Text('Back to sign in'),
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
