/// One row of the server-backed `public.online_games` table.
class OnlineGame {
  const OnlineGame({
    required this.id,
    required this.whiteId,
    this.blackId,
    required this.status,
    required this.fen,
    required this.moves,
    required this.turn,
    required this.minutes,
    required this.incrementSeconds,
    required this.whiteTimeMs,
    required this.blackTimeMs,
    this.turnStartedAt,
    this.winner,
    this.resultReason,
    this.whiteRatingDelta = 0,
    this.blackRatingDelta = 0,
  });

  final String id;
  final String whiteId;
  final String? blackId;
  final String status; // 'waiting' | 'active' | 'finished' | 'aborted'
  final String fen;
  final List<String> moves;
  final String turn; // 'w' | 'b'
  final int minutes;
  final int incrementSeconds;
  final int whiteTimeMs;
  final int blackTimeMs;
  final DateTime? turnStartedAt;
  final String? winner; // 'w' | 'b' | 'draw'
  final String? resultReason;
  final int whiteRatingDelta;
  final int blackRatingDelta;

  bool get isWaiting => status == 'waiting';
  bool get isActive => status == 'active';
  bool get isFinished => status == 'finished';
  bool get isDaily => minutes >= 1440;

  /// Returns remaining clock milliseconds for [side], subtracting elapsed
  /// time since `turnStartedAt` if it is currently that side's turn.
  int remainingMsFor(String side, {DateTime? now}) {
    final base = side == 'w' ? whiteTimeMs : blackTimeMs;
    if (!isActive || turn != side || turnStartedAt == null) return base;
    final current = now ?? DateTime.now().toUtc();
    final elapsed = current.difference(turnStartedAt!.toUtc()).inMilliseconds;
    final left = base - (elapsed > 0 ? elapsed : 0);
    return left < 0 ? 0 : left;
  }

  factory OnlineGame.fromJson(Map<String, dynamic> row) => OnlineGame(
        id: row['id'] as String,
        whiteId: row['white_id'] as String,
        blackId: row['black_id'] as String?,
        status: (row['status'] as String?) ?? 'waiting',
        fen: (row['fen'] as String?) ??
            'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        moves: [
          for (final m in (row['moves'] as List<dynamic>? ?? const []))
            m.toString(),
        ],
        turn: (row['turn'] as String?) ?? 'w',
        minutes: (row['minutes'] as num?)?.toInt() ?? 10,
        incrementSeconds: (row['increment_seconds'] as num?)?.toInt() ?? 0,
        whiteTimeMs: (row['white_time_ms'] as num?)?.toInt() ?? 600000,
        blackTimeMs: (row['black_time_ms'] as num?)?.toInt() ?? 600000,
        turnStartedAt: row['turn_started_at'] != null
            ? DateTime.tryParse(row['turn_started_at'].toString())
            : null,
        winner: row['winner'] as String?,
        resultReason: row['result_reason'] as String?,
        whiteRatingDelta: (row['white_rating_delta'] as num?)?.toInt() ?? 0,
        blackRatingDelta: (row['black_rating_delta'] as num?)?.toInt() ?? 0,
      );
}
