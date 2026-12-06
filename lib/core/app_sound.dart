import 'package:audioplayers/audioplayers.dart';
import 'package:sarzmate/core/app_log.dart';
import 'package:sarzmate/core/app_settings.dart';

/// Short sound effects. Every call does nothing when the "Board sounds"
/// switch in Profile is off, and a sound problem never crashes a game.
///
/// Files live in assets/sounds/ (declare that folder in pubspec.yaml).
class AppSound {
  AppSound._();

  static final Map<String, AudioPlayer> _players = {};

  static AudioPlayer _player(String asset) {
    return _players.putIfAbsent(asset, () {
      final p = AudioPlayer();
      p.setPlayerMode(PlayerMode.lowLatency); // short effects start fast
      return p;
    });
  }

  static Future<void> _play(String asset) async {
    if (!AppSettings.sounds.value) return;
    try {
      await _player(asset).play(AssetSource(asset));
    } catch (e) {
      AppLog.d('Sound failed ($asset): $e');
    }
  }

  /// A player taps their side of the clock.
  static void tap() => _play('sounds/tap.wav');

  /// A piece is moved on the board.
  static void move() => _play('sounds/move.wav');

  /// Last 10 seconds: one beep per second.
  static void low() => _play('sounds/low.wav');

  /// Time ran out, or the game ended.
  static void end() => _play('sounds/end.wav');
}