import 'package:chess/chess.dart' as ch;
import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/data/models/puzzle.dart';

void main() {
  test('All puzzles have legal solutions and mate puzzles end in checkmate', () {
    for (final p in samplePuzzles) {
      final board = ch.Chess.fromFEN(p.fen);
      expect(p.solution, isNotEmpty, reason: '${p.id} has empty solution');

      for (final uci in p.solution) {
        final from = uci.substring(0, 2);
        final to = uci.substring(2, 4);
        final ok = board.move({'from': from, 'to': to, 'promotion': 'q'});
        expect(ok, isTrue,
            reason: 'Puzzle ${p.id} (${p.theme}) illegal move $uci in ${board.fen}');
      }

      if (p.theme.toLowerCase().contains('mate')) {
        expect(board.in_checkmate, isTrue,
            reason: 'Puzzle ${p.id} (${p.theme}) did not end in checkmate');
      }
    }
  });
}
