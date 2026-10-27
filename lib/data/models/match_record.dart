enum MatchResult { won, lost, draw }

class MatchRecord {
  const MatchRecord({
    required this.opponent,
    required this.mode,
    required this.timeLabel,
    required this.result,
    required this.ratingChange,
    required this.date,
  });

  final String opponent;
  final String mode; // Bullet / Blitz / Rapid
  final String timeLabel; // "10 min"
  final MatchResult result;
  final int ratingChange;
  final String date;
}

/// Fake history, newest first. Part 2A reads real games from the phone.
const fakeMatches = [
  MatchRecord(opponent: 'aara_knight', mode: 'Rapid', timeLabel: '10 min', result: MatchResult.won, ratingChange: 18, date: 'Today'),
  MatchRecord(opponent: 'MateMaster', mode: 'Blitz', timeLabel: '5 min', result: MatchResult.lost, ratingChange: -11, date: 'Today'),
  MatchRecord(opponent: 'royal_rook', mode: 'Rapid', timeLabel: '10 min', result: MatchResult.draw, ratingChange: 1, date: 'Yesterday'),
  MatchRecord(opponent: 'ChessNova', mode: 'Bullet', timeLabel: '1 min', result: MatchResult.won, ratingChange: 14, date: 'Yesterday'),
  MatchRecord(opponent: 'pawn_storm', mode: 'Blitz', timeLabel: '5 min', result: MatchResult.won, ratingChange: 6, date: '2 days ago'),
  MatchRecord(opponent: 'EndgameEli', mode: 'Rapid', timeLabel: '10 min', result: MatchResult.won, ratingChange: 5, date: '3 days ago'),
  MatchRecord(opponent: 'knightrider', mode: 'Blitz', timeLabel: '3 min', result: MatchResult.lost, ratingChange: -19, date: '4 days ago'),
  MatchRecord(opponent: 'QueenGambit', mode: 'Rapid', timeLabel: '10 min', result: MatchResult.won, ratingChange: 4, date: '5 days ago'),
];