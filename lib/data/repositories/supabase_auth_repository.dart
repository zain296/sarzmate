import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/core/app_log.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';

/// Accounts on Supabase (Auth + the `profiles` table).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseClient get _db => Supabase.instance.client;

  // ---------- Reading ----------

  /// Loads the profile row of [authUser] and publishes it as the current user.
  Future<AppUser> _loadProfile(User authUser) async {
    final row =
    await _db.from('profiles').select().eq('id', authUser.id).single();
    final user = AppUser.fromProfile(row, email: authUser.email ?? '');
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
      // Probably no internet. The phone still has a valid login, so let the
      // person in with basic details. (Phase 1: cache the profile instead.)
      AppLog.d('Could not load profile, using saved login only: $e');
      final user = AppUser(
        id: authUser.id,
        email: authUser.email ?? '',
        username: 'player',
        usernameSet: true,
        fullName: (authUser.userMetadata?['full_name'] as String?) ?? '',
      );
      CurrentUser.user.value = user;
      return user;
    }
  }

  // ---------- Signing in and up ----------

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _db.auth
          .signInWithPassword(email: email.trim(), password: password);
      final authUser = res.user;
      if (authUser == null) {
        throw const AuthFailure('Could not sign in. Please try again.');
      }
      return await _loadProfile(authUser);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } on PostgrestException catch (e) {
      AppLog.d('Profile load failed: ${e.code} ${e.message}');
      throw const AuthFailure('Signed in, but your profile could not be loaded.');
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
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        // The database trigger copies this into the new profile row.
        data: {'full_name': fullName.trim()},
      );
      final authUser = res.user;
      // No session yet = "Confirm email" is on, so they must check their inbox.
      if (res.session == null || authUser == null) return null;
      return await _loadProfile(authUser);
    } on AuthException catch (e) {
      throw AuthFailure(_authMessage(e));
    } on PostgrestException catch (e) {
      AppLog.d('Profile load failed: ${e.code} ${e.message}');
      throw const AuthFailure('Account created, but your profile could not be loaded.');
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

  @override
  Future<AppUser> chooseUsername(String username) async {
    final authUser = _db.auth.currentUser;
    if (authUser == null) {
      throw const AuthFailure('You are signed out. Please sign in again.');
    }
    try {
      final row = await _db
          .from('profiles')
          .update({'username': username.trim()})
          .eq('id', authUser.id)
          .select()
          .single();
      final user = AppUser.fromProfile(row, email: authUser.email ?? '');
      CurrentUser.user.value = user;
      return user;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AuthFailure('That username is already taken.');
      }
      if (e.code == '23514') {
        throw const AuthFailure('Use 3 to 20 letters, numbers or underscores.');
      }
      if (e.code == 'P0001') {
        // Raised by our own database rule: a username can be set only once.
        throw AuthFailure(e.message);
      }
      throw const AuthFailure('Could not save your username. Please try again.');
    } catch (e) {
      throw AuthFailure(_fallbackMessage(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _db.auth.signOut();
    } catch (_) {
      // No internet: at least remove the login from this phone.
      try {
        await _db.auth.signOut(scope: SignOutScope.local);
      } catch (e) {
        AppLog.d('Local sign out failed');
      }
    }
    CurrentUser.user.value = null;
  }

  // ---------- Friendly messages ----------

  String _authMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Incorrect email or password.';
    if (m.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox.';
    }
    if (m.contains('already registered') || m.contains('already been registered')) {
      return 'An account with this email already exists.';
    }
    if (m.contains('rate limit') || e.statusCode?.toString() == '429') {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (_looksLikeNetworkError(e.toString())) {
      return 'No internet connection. Please check it and try again.';
    }
    return e.message;
  }

  String _fallbackMessage(Object e) {
    if (_looksLikeNetworkError(e.toString())) {
      return 'No internet connection. Please check it and try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  bool _looksLikeNetworkError(String text) {
    final t = text.toLowerCase();
    return t.contains('socketexception') ||
        t.contains('failed host lookup') ||
        t.contains('clientexception') ||
        t.contains('timeout');
  }
}