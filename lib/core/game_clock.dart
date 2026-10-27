import 'dart:async';
import 'package:flutter/foundation.dart';

/// "05:00" style text for a number of milliseconds.
String formatClock(int ms) {
  final totalSeconds = (ms / 1000).ceil();
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

/// Chosen time settings (used by the Chess clock tab).
class ClockConfig {
  const ClockConfig({required this.minutes, required this.increment});
  final int minutes;
  final int increment; // seconds added after every move
}

/// A two-player chess clock. Each side has a ValueNotifier, so a tick
/// redraws only the clock text and never the board.
class GameClock {
  GameClock({required int minutes, int incrementSeconds = 0, this.onFlag})
      : _initialMs = minutes * 60000,
        _incrementMs = incrementSeconds * 1000,
        whiteMs = ValueNotifier(minutes * 60000),
        blackMs = ValueNotifier(minutes * 60000);

  final int _initialMs;
  final int _incrementMs;
  final ValueNotifier<int> whiteMs;
  final ValueNotifier<int> blackMs;

  /// Called when a side runs out of time ('w' or 'b').
  final void Function(String side)? onFlag;

  String? running; // whose clock is ticking: 'w', 'b' or null
  Timer? _timer;
  DateTime _last = DateTime.now();

  ValueNotifier<int> _of(String side) => side == 'w' ? whiteMs : blackMs;

  void start(String side) {
    running = side;
    _last = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  /// Subtract the real time that passed. Using the clock time (not "100 ms
  /// per tick") means the clock never drifts if a tick is late.
  void _tick() {
    if (running == null) return;
    final now = DateTime.now();
    final passed = now.difference(_last).inMilliseconds;
    _last = now;
    final side = running!;
    final clock = _of(side);
    var left = clock.value - passed;
    if (left < 0) left = 0;
    clock.value = left;
    if (left == 0) {
      pause();
      onFlag?.call(side);
    }
  }

  /// A move was made: the other side's clock starts.
  void switchTo(String side) {
    if (running == null) {
      start(side);
      return;
    }
    _tick();
    if (running == null) return; // someone just ran out of time
    _of(running!).value += _incrementMs; // increment for the side that moved
    running = side;
    _last = DateTime.now();
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    running = null;
  }

  void reset() {
    pause();
    whiteMs.value = _initialMs;
    blackMs.value = _initialMs;
  }

  void dispose() {
    _timer?.cancel();
    whiteMs.dispose();
    blackMs.dispose();
  }
}