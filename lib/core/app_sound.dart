import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:sarzmate/core/app_log.dart';
import 'package:sarzmate/core/app_settings.dart';

/// Calm, soft sound effects. Every call does nothing when the "Board sounds"
/// switch in Profile is off, and a sound problem never crashes a game.
class AppSound {
  AppSound._();

  static final Map<String, AudioPlayer> _players = {};

  static AudioPlayer _player(String asset) {
    return _players.putIfAbsent(asset, () {
      final p = AudioPlayer();
      p.setReleaseMode(ReleaseMode.stop);
      p.setVolume(0.55);
      if (!kIsWeb) {
        p.setPlayerMode(PlayerMode.lowLatency);
      }
      return p;
    });
  }

  static Future<void> _play(String asset) async {
    if (!AppSettings.sounds.value) return;
    try {
      final player = _player(asset);
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (e) {
      AppLog.d('Sound failed ($asset): $e');
    }
  }

  /// A player taps their side of the clock.
  static void tap() => _play('sounds/tap.wav');

  /// A piece is moved on the board.
  static void move() => _play('sounds/move.wav');

  /// A piece captures another piece on the board.
  static void capture() => _play('sounds/capture.wav');

  /// Last 10 seconds: one soft chime per second.
  static void low() => _play('sounds/low.wav');

  /// Time ran out, or the game ended.
  static void end() => _play('sounds/end.wav');
}
