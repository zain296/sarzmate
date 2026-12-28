import 'dart:typed_data';
import 'package:sarzmate/data/models/app_user.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  Future<AppUser?> restoreSession();

  // Email OTP authentication
  Future<void> sendEmailOtp(String email);

  Future<AppUser> verifyEmailOtp({
    required String email,
    required String token,
  });

  // Google authentication
  Future<void> signInWithGoogle();

  /// Emits when an external sign-in (such as Google OAuth) completes.
  Stream<bool> get signedInEvents;

  /// Emits when the user opens a password-recovery deep link.
  Stream<bool> get passwordRecoveryEvents;

  // Legacy password methods retained for compatibility.
  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<AppUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  /// Checks the database before sending any reset mail.
  Future<bool> isEmailRegistered(String email);

  /// Sends a one-time recovery code to an already-registered email.
  Future<void> sendPasswordResetOtp(String email);

  /// Verifies the password-reset OTP so the user can update password in-app.
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String token,
  });

  Future<void> updatePassword(String newPassword);

  // Username & profile updates
  Future<AppUser> chooseUsername(String username);

  Future<AppUser> completeSignupPassword({
    required String fullName,
    required String password,
  });

  Future<AppUser> updateFullName(String fullName);

  Future<AppUser> updateAvatar(String avatarUrl);

  /// Uploads raw image bytes to Supabase Storage (`avatars` bucket) and saves
  /// the resulting public URL on the player's profile.
  Future<AppUser> uploadAvatarBytes(
    Uint8List bytes, {
    String extension = 'jpg',
  });

  Future<void> signOut();
}