import 'package:flutter/foundation.dart';

/// Logging that does nothing in release builds.
/// Never pass passwords, tokens or personal data to it.
class AppLog {
  AppLog._();

  static void d(String message) {
    if (kDebugMode) debugPrint('[SarzMate] $message');
  }
}