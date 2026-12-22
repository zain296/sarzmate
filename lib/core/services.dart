import 'package:sarzmate/data/repositories/auth_repository.dart';
import 'package:sarzmate/data/repositories/supabase_auth_repository.dart';

/// The one place where the app picks its backend.
/// Screens use [authRepository] and never mention Supabase directly.
/// (Top-level variables are created on first use, which is after
/// Supabase.initialize() in main.dart.)
final AuthRepository authRepository = SupabaseAuthRepository();