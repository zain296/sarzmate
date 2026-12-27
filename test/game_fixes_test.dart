import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/data/models/match_record.dart';

void main() {
  group('Clock resume and saved game state', () {
    test('GameClock restores exact remaining milliseconds for both sides', () {
      final clock = GameClock(
        minutes: 10,
        incrementSeconds: 3,
        initialWhiteMs: 123456,
        initialBlackMs: 54321,
      );
      expect(clock.whiteMs.value, 123456);
      expect(clock.blackMs.value, 54321);
      clock.dispose();
    });

    test('SavedGame round-trips moves, startFen, and remaining clocks', () {
      const saved = SavedGame(
        label: 'VS COMPUTER',
        title: 'Intermediate bot',
        whiteName: 'You',
        whiteSub: '1200',
        blackName: 'SarzBot',
        blackSub: 'Intermediate',
        fen: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2',
        youSide: 'w',
        vsBot: true,
        botLevel: 2,
        minutes: 5,
        increment: 2,
        moveCount: 2,
        startFen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        moves: ['e4', 'e5'],
        whiteMs: 295000,
        blackMs: 298000,
      );
      final restored = SavedGame.fromJson(saved.toJson());
      expect(restored.moves, ['e4', 'e5']);
      expect(restored.whiteMs, 295000);
      expect(restored.blackMs, 298000);
      expect(restored.startFen, saved.startFen);
    });

    test('restoreMoves rebuilds move list and threefold repetition history', () {
      final game = ChessGame();
      final ok = game.restoreMoves([
        'Nf3', 'Nf6', 'Ng1', 'Ng8',
        'Nf3', 'Nf6', 'Ng1', 'Ng8',
      ]);
      expect(ok, isTrue);
      expect(game.sans.length, 8);
      expect(game.inThreefoldRepetition, isTrue);
      expect(game.result, 'Draw by threefold repetition.');
      game.dispose();
    });
  });

  group('Pawn promotion', () {
    test('Supports underpromotion to knight, rook, bishop, and queen', () {
      for (final promo in ['q', 'r', 'b', 'n']) {
        final game = ChessGame(fen: '4k3/P7/8/8/8/8/8/4K3 w - - 0 1');
        expect(game.isPromotionMove('a7', 'a8'), isTrue);
        game.playHumanWithPromotion('a7', 'a8', promo);
        final expectedPiece = promo.toUpperCase();
        expect(game.board[0][0], expectedPiece);
        game.dispose();
      }
    });
  });

  group('FIDE timeout insufficient mating material', () {
    test('Draw when opponent has lone king, single bishop, or single knight', () {
      final loneKing = ChessGame(fen: '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(loneKing.hasSufficientMatingMaterial('b'), isFalse);
      expect(loneKing.timeoutResult('w'), contains('Draw'));
      loneKing.dispose();

      final oneBishop = ChessGame(fen: '4k3/5b2/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(oneBishop.hasSufficientMatingMaterial('b'), isFalse);
      expect(oneBishop.timeoutResult('w'), contains('Draw'));
      oneBishop.dispose();

      final oneKnight = ChessGame(fen: '4k3/5n2/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(oneKnight.hasSufficientMatingMaterial('b'), isFalse);
      expect(oneKnight.timeoutResult('w'), contains('Draw'));
      oneKnight.dispose();
    });

    test('Loss when opponent has pawn, rook, queen, or two knights', () {
      final pawn = ChessGame(fen: '4k3/5p2/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(pawn.hasSufficientMatingMaterial('b'), isTrue);
      expect(pawn.timeoutResult('w'), 'Time is up. Black wins.');
      pawn.dispose();

      final rook = ChessGame(fen: '4k3/5r2/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(rook.hasSufficientMatingMaterial('b'), isTrue);
      expect(rook.timeoutResult('w'), 'Time is up. Black wins.');
      rook.dispose();

      final twoKnights = ChessGame(fen: '4k3/5nn1/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(twoKnights.hasSufficientMatingMaterial('b'), isTrue);
      expect(twoKnights.timeoutResult('w'), 'Time is up. Black wins.');
      twoKnights.dispose();
    });

    test('Same-color bishops cannot mate; opposite-color bishops can', () {
      // c8 (0+2 even) and f5 (3+5 even) -> same square color
      final sameColor = ChessGame(fen: '2b1k3/8/8/5b2/8/8/4P3/4K3 w - - 0 1');
      expect(sameColor.hasSufficientMatingMaterial('b'), isFalse);
      sameColor.dispose();

      // c8 (0+2 even) and d8 (0+3 odd) -> opposite square colors
      final oppColor = ChessGame(fen: '2bbk3/8/8/8/8/8/4P3/4K3 w - - 0 1');
      expect(oppColor.hasSufficientMatingMaterial('b'), isTrue);
      oppColor.dispose();
    });
  });
}
