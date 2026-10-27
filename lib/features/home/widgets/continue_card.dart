import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/features/game/board_view.dart';
import 'package:sarzmate/features/game/game_screen.dart';

// A fake "game in progress" (an Italian Game opening).
const _fen = 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4';

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final moveNumber = _fen.split(' ').last; // last part of a FEN = move number

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gamePanel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const InitialsBadge('sara_knight',
                  size: 36,
                  round: true,
                  background: AppColors.gameCard,
                  foreground: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Continue vs. sara_knight',
                        style: text.titleMedium?.copyWith(color: Colors.white)),
                    Text('● Your move · 12:38 left',
                        style:
                        text.bodySmall?.copyWith(color: Colors.white60)),
                  ],
                ),
              ),
              Text('Move $moveNumber',
                  style: text.bodySmall?.copyWith(color: Colors.white60)),
            ],
          ),
          const SizedBox(height: 14),
          const MiniBoard(fen: _fen),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.clockWhiteSide,
                  foregroundColor: AppColors.lightText),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const GameScreen(
                    config: GameConfig(
                      label: 'ONLINE GAME',
                      title: 'vs. sara_knight',
                      whiteName: 'Diya',
                      whiteSub: '1,248 rating',
                      blackName: 'sara_knight',
                      blackSub: '1,265 rating',
                      vsBot: true,
                      minutes: 10,
                      startFen: _fen,
                    ),
                  ),
                ),
              ),
              child: const Text('Resume game'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small, non-interactive board for a position.
/// Also used in the match replay on the History tab.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.fen});
  final String fen;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CustomPaint(painter: _MiniBoardPainter(fen)),
        ),
      ),
    );
  }
}

/// A CustomPainter draws straight onto a canvas, like paper.
class _MiniBoardPainter extends CustomPainter {
  _MiniBoardPainter(this.fen);
  final String fen;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    final board = ChessGame.parseBoard(fen);

    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        // Top-left square (a8) is a light square.
        final color =
        (r + c) % 2 == 0 ? AppColors.boardLight : AppColors.boardDark;
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          Paint()..color = color,
        );

        final piece = board[r][c];
        if (piece.isEmpty) continue;
        final isWhite = piece == piece.toUpperCase();
        final painter = TextPainter(
          text: TextSpan(
            text: pieceGlyph(piece),
            style: TextStyle(
              fontSize: cell * 0.8,
              height: 1,
              color: isWhite ? Colors.white : const Color(0xFF14201B),
              shadows: isWhite
                  ? const [Shadow(color: Color(0xFF14201B), blurRadius: 2)]
                  : null,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(
          canvas,
          Offset(c * cell + (cell - painter.width) / 2,
              r * cell + (cell - painter.height) / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MiniBoardPainter old) => old.fen != fen;
}