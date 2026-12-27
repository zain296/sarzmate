import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/core/app_log.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseClient get _db => Supabase.instance.client;

  // --------------------------------------------------
  // PROFILE
  // --------------------------------------------------

  Future<AppUser> _loadProfile(User authUser) async {
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .single();

    final user = AppUser.fromProfile(
      row,
      email: authUser.email ?? '',
    );

    CurrentUser.user.value = user;
    return user;
  }

  @override
  Future<AppUser?> restoreSession() async {
    final authUser = _db.auth.currentUser;

    if (authUser == null) return null;

    try {
      return await _loadProfile(authUser);
    } catch (e) {
      AppLog.d('Could not load profile: $e');

      final user = AppUser(
        id: authUser.id,
        email: authUser.email ?? '',
        username: 'player',
        usernameSet: false,
        fullName: '',
      );

      CurrentUser.user.value = user;
      return user;
    }
  }

  // --------------------------------------------------
  // EMAIL OTP
  // --------------------------------------------------

  @override
  Future<void> sendEmailOtp(String email) async {
    try {
      await _db.auth.signInWithOtp(
        email: email.trim(),
        shouldCreateUser: true,
        emailRedirectTo:
            kIsWeb ? Uri.base.origin : 'com.sarzmate.sarzmate://login-callback/',
      );
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<AppUser> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _db.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.email,
      );

      final authUser = response.user;

      if (authUser == null) {
        throw const AuthFailure(
          'Verification failed. Please try again.',
        );
      }

      return await _loadProfile(authUser);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } on PostgrestException catch (e) {
      AppLog.d('Profile loading failed: ${e.message}');
      throw const AuthFailure(
        'Email verified, but your profile could not be loaded.',
      );
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  // --------------------------------------------------
  // GOOGLE SIGN-IN
  // --------------------------------------------------

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _db.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'com.sarzmate.sarzmate://login-callback/',
        queryParams: {
          'prompt': 'select_account',
        },
      );
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Stream<bool> get signedInEvents => _db.auth.onAuthStateChange
      .where((data) => data.event == AuthChangeEvent.signedIn)
      .map((_) => true);

  // --------------------------------------------------
  // LEGACY PASSWORD AUTH
  // Kept temporarily so existing screens still compile.
  // --------------------------------------------------

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _db.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final authUser = response.user;

      if (authUser == null) {
        throw const AuthFailure('Could not sign in.');
      }

      return await _loadProfile(authUser);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<AppUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );

      final authUser = response.user;

      if (response.session == null || authUser == null) {
        return null;
      }

      return await _loadProfile(authUser);
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _db.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  // --------------------------------------------------
  // USERNAME
  // --------------------------------------------------

  @override
  Future<AppUser> chooseUsername(String username) async {
    final authUser = _db.auth.currentUser;

    if (authUser == null) {
      throw const AuthFailure(
        'You are signed out. Please sign in again.',
      );
    }

    try {
      final row = await _db
          .from('profiles')
          .update({'username': username.trim()})
          .eq('id', authUser.id)
          .select()
          .single();

      final user = AppUser.fromProfile(
        row,
        email: authUser.email ?? '',
      );

      CurrentUser.user.value = user;
      return user;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('That username is already taken.');
      }

      if (e.code == '23514') {
        throw const AuthFailure(
          'Use 3 to 20 letters, numbers or underscores.',
        );
      }

      if (e.code == 'P0001') {
        throw AuthFailure(e.message);
      }

      throw const AuthFailure(
        'Could not save your username. Please try again.',
      );
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<AppUser> completeSignupPassword({
    required String fullName,
    required String password,
  }) async {
    final authUser = _db.auth.currentUser;
    if (authUser == null) {
      throw const AuthFailure('Please verify your email first.');
    }

    try {
      await _db.auth.updateUser(
        UserAttributes(
          password: password,
          data: {'full_name': fullName.trim()},
        ),
      );

      final row = await _db
          .from('profiles')
          .update({'full_name': fullName.trim()})
          .eq('id', authUser.id)
          .select()
          .single();

      final user = AppUser.fromProfile(row, email: authUser.email ?? '');
      CurrentUser.user.value = user;
      return user;
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } on PostgrestException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<AppUser> updateFullName(String fullName) async {
    final authUser = _db.auth.currentUser;
    if (authUser == null) {
      throw const AuthFailure('You are signed out. Please sign in again.');
    }

    try {
      final row = await _db
          .from('profiles')
          .update({'full_name': fullName.trim()})
          .eq('id', authUser.id)
          .select()
          .single();

      final user = AppUser.fromProfile(row, email: authUser.email ?? '');
      CurrentUser.user.value = user;
      return user;
    } on PostgrestException catch (e) {
      throw AuthFailure(e.message);
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  // --------------------------------------------------
  // SIGN OUT
  // --------------------------------------------------

  @override
  Future<void> signOut() async {
    try {
      await _db.auth.signOut();
    } catch (_) {
      try {
        await _db.auth.signOut(
          scope: SignOutScope.local,
        );
      } catch (e) {
        AppLog.d('Local sign out failed: $e');
      }
    }

    CurrentUser.user.value = null;
  }

  // --------------------------------------------------
  // ERROR MESSAGES
  // --------------------------------------------------

  String _authMessage(AuthException e) {
    final message = e.message.toLowerCase();

    if (message.contains('invalid login')) {
      return 'Invalid login details. Please try again.';
    }

    if (message.contains('invalid') &&
        message.contains('otp')) {
      return 'Incorrect or expired verification code.';
    }

    if (message.contains('expired')) {
      return 'Your verification code has expired. Request a new one.';
    }

    if (message.contains('already registered') ||
        message.contains('already been registered')) {
      return 'An account with this email already exists.';
    }

    if (message.contains('rate limit') ||
        e.statusCode == '429') {
      return 'Too many attempts. Please wait and try again.';
    }

    if (_looksLikeNetworkError(e.toString())) {
      return 'No internet connection. Please check it and try again.';
    }

    return e.message;
  }

  String _fallbackMessage(Object error) {
    if (_looksLikeNetworkError(error.toString())) {
      return 'No internet connection. Please check it and try again.';
    }

    return 'Something went wrong. Please try again.';
  }

  bool _looksLikeNetworkError(String text) {
    final value = text.toLowerCase();

    return value.contains('socketexception') ||
        value.contains('failed host lookup') ||
        value.contains('clientexception') ||
        value.contains('timeout');
  }
}