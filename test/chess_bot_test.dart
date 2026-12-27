import 'package:chess/chess.dart' as ch;
import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/core/chess_bot.dart';

void main() {
  test('ChessBot returns a legal move for every difficulty level', () {
    const startFen =
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

    for (var level = 0; level <= ChessBot.maxLevel; level++) {
      final move = ChessBot.pickMoveSync(startFen, level);
      expect(move, isNotNull, reason: 'level $level should return a move');

      final board = ch.Chess.fromFEN(startFen);
      final ok = board.move({
        'from': move!.from,
        'to': move.to,
        'promotion': move.promotion,
      });
      expect(ok, isTrue, reason: 'level $level move should be legal');
    }
  });

  test('ChessBot finds mate-in-1 at Intermediate and above', () {
    // White Queen on h5, Bishop on c4 vs Black King on e8 (Qh5xf7#).
    const mateInOneFen =
        'r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4';

    for (var level = 2; level <= ChessBot.maxLevel; level++) {
      final move = ChessBot.pickMoveSync(mateInOneFen, level);
      expect(move, isNotNull);

      final board = ch.Chess.fromFEN(mateInOneFen);
      board.move({
        'from': move!.from,
        'to': move.to,
        'promotion': move.promotion,
      });
      expect(board.in_checkmate, isTrue,
          reason: 'level $level should find Qxf7#');
    }
  });

  test('ChessBot returns null when position is already checkmate', () {
    // Fool's mate position (White is checkmated).
    const checkmatedFen =
        'rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3';

    expect(ChessBot.pickMoveSync(checkmatedFen, 2), isNull);
  });
}
