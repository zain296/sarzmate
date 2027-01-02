import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/core/app_settings.dart';
import 'package:sarzmate/core/local_store.dart';

/// Bridges Android 13+ notification permission and native local system
/// notifications without extra Gradle plugin dependencies.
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

  static Future<void> showSystemNotification({
    required String title,
    required String body,
    int? id,
  }) async {
    if (kIsWeb || !AppSettings.notifications.value) return;
    try {
      await _channel.invokeMethod<bool>('showNotification', {
        'title': title,
        'body': body,
        if (id != null) 'id': id,
      });
    } catch (_) {
      // Safely ignored on non-Android platforms or tests.
    }
  }
}
