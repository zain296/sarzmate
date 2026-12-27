import 'package:shared_preferences/shared_preferences.dart';

/// Safe persistent key-value storage backed by [SharedPreferences].
/// Gracefully no-ops in headless tests if not initialized.
class LocalStore {
  LocalStore._();

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _prefs = null;
    }
  }

  static bool? getBool(String key) => _prefs?.getBool(key);
  static Future<void> setBool(String key, bool value) async {
    await _prefs?.setBool(key, value);
  }

  static int? getInt(String key) => _prefs?.getInt(key);
  static Future<void> setInt(String key, int value) async {
    await _prefs?.setInt(key, value);
  }

  static String? getString(String key) => _prefs?.getString(key);
  static Future<void> setString(String key, String value) async {
    await _prefs?.setString(key, value);
  }

  static Future<void> remove(String key) async {
    await _prefs?.remove(key);
  }
}
