import 'dart:math' as math;

/// Pure Dart mirror of the server-side FIDE-style Elo calculation in
/// `supabase/migrations/001_online_multiplayer_and_ratings.sql`.
///
/// NOTE: The app NEVER writes ratings directly to the database. Authoritative
/// rating updates happen strictly inside the `finish_online_game` RPC.
class FideRating {
  FideRating._();

  static int kFactor({required int rating, required int gamesPlayed}) {
    if (gamesPlayed < 30) return 40;
    if (rating >= 2400) return 10;
    return 20;
  }

  static double expectedScore({
    required int playerRating,
    required int opponentRating,
  }) {
    return 1.0 /
        (1.0 + math.pow(10.0, (opponentRating - playerRating) / 400.0));
  }

  /// Computes the integer rating change for a player.
  /// [score] must be `1.0` (win), `0.5` (draw), or `0.0` (loss).
  static int calculateDelta({
    required int playerRating,
    required int opponentRating,
    required double score,
    required int gamesPlayed,
  }) {
    final k = kFactor(rating: playerRating, gamesPlayed: gamesPlayed);
    final expected = expectedScore(
      playerRating: playerRating,
      opponentRating: opponentRating,
    );
    return (k * (score - expected)).round();
  }
}
