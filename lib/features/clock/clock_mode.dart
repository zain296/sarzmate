import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Tells the app shell when the chess clock is running full screen.
/// While it is, the shell hides the top bar and the navigation bar, and the
/// phone's own status/navigation bars are hidden too.
///
/// The running clock "owns" this mode, so an old clock that is being closed
/// can never switch it off for a new one.
class ClockMode {
  ClockMode._();

  static final ValueNotifier<bool> fullscreen = ValueNotifier(false);

  static Object? _owner;
  static Future<void> Function()? _onBack;

  /// The clock opened. [onBack] is called when the user presses Back.
  static void enter(Object owner, Future<void> Function() onBack) {
    _owner = owner;
    _onBack = onBack;
    fullscreen.value = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// The clock closed. Does nothing if another clock has taken over.
  static void leave(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _onBack = null;
    fullscreen.value = false;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// For dispose(): the widget tree is locked there, so wait for the frame.
  static void leaveAfterFrame(Object owner) {
    SchedulerBinding.instance.addPostFrameCallback((_) => leave(owner));
  }

  /// The shell forwards the Android Back button here.
  static Future<void> requestBack() async {
    await _onBack?.call();
  }
}