import 'package:flutter/foundation.dart';

/// Profile toggles. They live in memory now; Phase 6c saves them on the phone.
class AppSettings {
  AppSettings._();
  static final ValueNotifier<bool> notifications = ValueNotifier(true);
  static final ValueNotifier<bool> sounds = ValueNotifier(true);
}