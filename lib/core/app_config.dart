/// Settings that come from outside the code.
///
/// They are given when the app starts, so they never sit in a Dart file
/// that you commit to Git:
///   flutter run --dart-define-from-file=env.json
///
/// env.json looks like this (and is listed in .gitignore):
///   { "SUPABASE_URL": "https://xxxx.supabase.co", "SUPABASE_KEY": "sb_publishable_..." }
///
/// SUPABASE_KEY is the PUBLISHABLE (or "anon") key. It is meant to be inside
/// the app: your data is protected by the database rules (RLS), not by hiding
/// this key. NEVER put the secret / service_role key in the app.
class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}