import 'package:sarzmate/data/models/app_user.dart';

/// A problem the user can understand, ready to show on screen.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Everything the screens need for accounts. Screens talk to this interface
/// only, so the backend behind it can change without touching the screens.
abstract class AuthRepository {
  /// The user from the login saved on this phone, or null if nobody is signed in.
  Future<AppUser?> restoreSession();

  Future<AppUser> signIn({required String email, required String password});

  /// Creates the account. Returns null when the person must first confirm
  /// their email (the app then asks them to check their inbox).
  Future<AppUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  /// Sets the username. It can be done once; after that it is locked.
  Future<AppUser> chooseUsername(String username);

  Future<void> signOut();
}