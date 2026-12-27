import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/core/local_store.dart';

/// Requests OS notification permission on Android 13+ strictly once per install
/// (persisted via [LocalStore]) without adding extra Gradle plugin dependencies.
class NotificationPermission {
  NotificationPermission._();

  static const _channel = MethodChannel('com.sarzmate.sarzmate/notifications');
  static const _askedKey = 'notification_permission_asked_v1';

  static Future<void> requestOnce() async {
    if (kIsWeb) return;
    if (LocalStore.getBool(_askedKey) == true) return;
    await LocalStore.setBool(_askedKey, true);
    try {
      await _channel.invokeMethod<bool>('requestPermission');
    } catch (_) {
      // Safely ignored on platforms without this channel (tests/desktop/iOS).
    }
  }
}
