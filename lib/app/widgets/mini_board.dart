import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/features/game/piece_image.dart';

/// A small, non-interactive board for a position.
/// Used on the Home tab and in the match replay on the History tab.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.fen});
  final String fen;

  @override
  Widget build(BuildContext context) {
    final board = ChessGame.parseBoard(fen);

    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LayoutBuilder(builder: (context, constraints) {
            final cell = constraints.maxWidth / 8;
            return Column(
              children: [
                for (var r = 0; r < 8; r++)
                  Row(
                    children: [
                      for (var c = 0; c < 8; c++)
                        SizedBox(
                          width: cell,
                          height: cell,
                          child: ColoredBox(
                            // Top-left square (a8) is a light square.
                            color: (r + c) % 2 == 0
                                ? AppColors.boardLight
                                : AppColors.boardDark,
                            child: board[r][c].isEmpty
                                ? null
                                : pieceImage(board[r][c], cell * 0.96),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}