import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/local_store.dart';

/// Profile toggles persisted locally across app restarts.
class AppSettings {
  AppSettings._();

  static const _notifKey = 'settings_notifications';
  static const _soundKey = 'settings_sounds';

  static final ValueNotifier<bool> notifications = ValueNotifier(true)
    ..addListener(() {
      LocalStore.setBool(_notifKey, notifications.value);
    });

  static final ValueNotifier<bool> sounds = ValueNotifier(true)
    ..addListener(() {
      LocalStore.setBool(_soundKey, sounds.value);
    });

  static void load() {
    final n = LocalStore.getBool(_notifKey);
    if (n != null) notifications.value = n;
    final s = LocalStore.getBool(_soundKey);
    if (s != null) sounds.value = s;
  }
}
