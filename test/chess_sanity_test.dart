import 'package:chess/chess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starting position is standard', () {
    final game = Chess();
    expect(
      game.fen,
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
    );
  });

  test('e4 is legal and changes the position', () {
    final game = Chess();
    game.move('e4');
    expect(game.fen.startsWith('rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b'), isTrue);
  });

  test("fool's mate ends the game", () {
    final game = Chess();
    for (final m in ['f3', 'e5', 'g4', 'Qh4#']) {
      final applied = game.move(m);
      expect(applied, isNotNull, reason: 'Move "$m" was rejected');
    }
    expect(game.in_checkmate, isTrue);
    expect(game.game_over, isTrue);
  });
}