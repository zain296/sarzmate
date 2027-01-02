import 'package:chess/chess.dart' as ch;
import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/data/models/puzzle.dart';

void main() {
  test('Library has at least 80 unique puzzles with no duplicate FENs', () {
    expect(samplePuzzles.length, greaterThanOrEqualTo(80));
    final ids = samplePuzzles.map((p) => p.id).toSet();
    expect(ids.length, equals(samplePuzzles.length), reason: 'Duplicate puzzle IDs found');
    final fens = samplePuzzles.map((p) => p.fen).toSet();
    expect(fens.length, equals(samplePuzzles.length), reason: 'Duplicate puzzle FENs found');
  });

  test('All puzzles have legal solutions and mate puzzles end in checkmate', () {
    final errors = <String>[];

    for (final p in samplePuzzles) {
      final boardPart = p.fen.split(' ').first;
      if (!boardPart.contains('K') || !boardPart.contains('k')) {
        errors.add('${p.id} (${p.theme}) FEN missing king: ${p.fen}');
        continue;
      }

      for (var lineIdx = 0; lineIdx < p.allLines.length; lineIdx++) {
        final line = p.allLines[lineIdx];
        if (line.isEmpty) {
          errors.add('${p.id} line $lineIdx is empty');
          continue;
        }
        try {
          final board = ch.Chess.fromFEN(p.fen);
          var okAll = true;
          for (final uci in line) {
            final from = uci.substring(0, 2);
            final to = uci.substring(2, 4);
            final promo = uci.length > 4 ? uci.substring(4, 5) : 'q';
            final ok = board.move({'from': from, 'to': to, 'promotion': promo});
            if (ok != true) {
              errors.add(
                  '${p.id} (${p.theme}) line $lineIdx illegal move $uci in ${board.fen}');
              okAll = false;
              break;
            }
          }
          if (okAll &&
              p.theme.toLowerCase().contains('mate') &&
              !board.in_checkmate) {
            errors.add(
                '${p.id} (${p.theme}) line $lineIdx did not end in checkmate (fen: ${board.fen})');
          }
        } catch (e) {
          errors.add('${p.id} (${p.theme}) threw $e (fen: ${p.fen})');
        }
      }
    }

    expect(errors, isEmpty, reason: errors.join('\n'));
  });

  test('p7, p11, p16, p17 fixes are verified with chess engine', () {
    // p11: After Re1, Black queen Qxe1+ is captured by Bxe1 (White wins Q for R).
    final p11 = samplePuzzles.firstWhere((p) => p.id == 'p11');
    final b11 = ch.Chess.fromFEN(p11.fen);
    expect(b11.move({'from': 'a1', 'to': 'e1'}), isTrue);
    expect(b11.move({'from': 'e2', 'to': 'e1'}), isTrue);
    expect(b11.in_check, isTrue);
    expect(b11.move({'from': 'c3', 'to': 'e1'}), isTrue,
        reason: 'White bishop on c3 must recapture the queen on e1');

    // p16: Both double-check mates Ng7# and Nc7# are accepted.
    final p16 = samplePuzzles.firstWhere((p) => p.id == 'p16');
    for (final uci in ['e6g7', 'e6c7']) {
      expect(p16.isMoveAccepted(0, uci), isTrue);
      final b16 = ch.Chess.fromFEN(p16.fen);
      expect(b16.move({'from': uci.substring(0, 2), 'to': uci.substring(2, 4)}), isTrue);
      expect(b16.in_checkmate, isTrue);
    }

    // p17: Both Bc6+ and Bg6+ are accepted discovered checks.
    final p17 = samplePuzzles.firstWhere((p) => p.id == 'p17');
    expect(p17.isMoveAccepted(0, 'e4c6'), isTrue);
    expect(p17.isMoveAccepted(0, 'e4g6'), isTrue);

    // p7: Every legal mate-in-1 move is accepted.
    final p7 = samplePuzzles.firstWhere((p) => p.id == 'p7');
    final b7 = ch.Chess.fromFEN(p7.fen);
    final mates = <String>[];
    for (final m in b7.moves({'verbose': true})) {
      final map = m as Map;
      final copy = ch.Chess.fromFEN(p7.fen);
      copy.move({'from': map['from'], 'to': map['to'], 'promotion': 'q'});
      if (copy.in_checkmate) mates.add('${map['from']}${map['to']}');
    }
    expect(mates, contains('g2g7'));
    for (final mate in mates) {
      expect(p7.isMoveAccepted(0, mate), isTrue,
          reason: 'p7 mate-in-1 move $mate should be accepted');
    }
  });
}
