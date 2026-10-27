import 'package:flutter/foundation.dart';

/// Part 1 fake. Real internet detection comes in Phase 6d.
/// A ValueNotifier holds one value and tells listeners when it changes.
class AppConnection {
  AppConnection._();
  static final ValueNotifier<bool> online = ValueNotifier(true);
}