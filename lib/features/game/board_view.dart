import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/features/game/piece_image.dart';

const _glyphs = {
  'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞', 'P': '♟\uFE0E',
};

String pieceGlyph(String piece) => '${_glyphs[piece.toUpperCase()]!}\uFE0E';

/// A piece drawn as two layers: an outline underneath, a solid fill on top.
/// White pieces are white with a dark edge, black pieces are near-black.
Widget pieceWidget(String piece, double size, {double opacity = 1}) {
  final isWhite = piece == piece.toUpperCase();
  final glyph = pieceGlyph(piece);
  final fill = isWhite ? const Color(0xFFFFFFFF) : const Color(0xFF1A1A1A);
  final edge = isWhite ? const Color(0xFF1A1A1A) : const Color(0x66FFFFFF);

  final outline = TextStyle(
    fontSize: size,
    height: 1,
    foreground: Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * (isWhite ? 0.08 : 0.04)
      ..strokeJoin = StrokeJoin.round
      ..color = edge,
  );

  final piece0 = SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Text(glyph, style: outline),
        Text(glyph, style: TextStyle(fontSize: size, height: 1, color: fill)),
      ],
    ),
  );
  return opacity < 1 ? Opacity(opacity: opacity, child: piece0) : piece0;
}

/// The interactive board. Give it a [ChessGame] and it does the rest.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.game});
  final ChessGame game;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: the board repaints on its own, not with the clocks.
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final board = game.board;
          return AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(builder: (context, constraints) {
              final cell = constraints.maxWidth / 8;
              // THE FIX: every row and every square gets a fixed size.
              // Before, a square shrank or grew to fit its piece.
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  children: [
                    for (var r = 0; r < 8; r++)
                      SizedBox(
                        height: cell,
                        child: Row(
                          children: [
                            for (var c = 0; c < 8; c++)
                              SizedBox(
                                width: cell,
                                height: cell,
                                child: _squareAt(board, r, c, cell),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            }),
          );
        },
      ),
    );
  }

  /// Row r, column c on screen -> which board square is it?
  Widget _squareAt(List<List<String>> board, int r, int c, double cell) {
    final file = game.flipped ? 7 - c : c; // 0 = a ... 7 = h
    final rank = game.flipped ? r + 1 : 8 - r; // 1 ... 8
    return _Square(
      game: game,
      name: '${'abcdefgh'[file]}$rank',
      piece: board[8 - rank][file],
      dark: (file + rank) % 2 == 1, // a1 is a dark square
      cell: cell,
    );
  }
}

class _Square extends StatelessWidget {
  const _Square({
    required this.game,
    required this.name,
    required this.piece,
    required this.dark,
    required this.cell,
  });

  final ChessGame game;
  final String name; // "e4"
  final String piece; // "" if empty
  final bool dark;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final isSelected = game.selected == name;
    final isTarget = game.targets.contains(name);
    final isLast = game.lastFrom == name || game.lastTo == name;
    // The king of the side to move glows red while in check.
    final isCheck =
        game.inCheck && piece == (game.turn == 'w' ? 'K' : 'k');

    // Start from the board color and blend soft highlights over it.
    var bg = dark ? AppColors.boardDark : AppColors.boardLight;
    if (isLast) bg = Color.alphaBlend(const Color(0x66F2C94C), bg);
    if (isSelected) bg = Color.alphaBlend(const Color(0x99F2C94C), bg);
    if (isCheck) bg = Color.alphaBlend(AppColors.lossRed.withValues(alpha: 0.6), bg);

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => game.dropMove(details.data, name),
      builder: (context, candidate, rejected) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => game.tapSquare(name),
        child: ColoredBox(
          color: bg,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isTarget) _targetMark(),
              if (piece.isNotEmpty) _piece(),
            ],
          ),
        ),
      ),
    );
  }

  /// A small dot on an empty target, a thin ring around a capturable piece.
  Widget _targetMark() {
    const mark = Color(0x4D102A20);
    if (piece.isEmpty) {
      return Container(
        width: cell * 0.28,
        height: cell * 0.28,
        decoration: const BoxDecoration(color: mark, shape: BoxShape.circle),
      );
    }
    return Container(
      width: cell * 0.9,
      height: cell * 0.9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: mark, width: cell * 0.07),
      ),
    );
  }

  Widget _piece() {
    final size = cell * 0.96; // pieces fill most of the square; tune this number
    final image = pieceImage(piece, size);
    if (!game.canMovePiece(piece)) return image; // not draggable
    return Draggable<String>(
      data: name, // the DragTarget receives the square we came from
      onDragStarted: () => game.select(name), // show legal moves while dragging
      feedback: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          width: cell * 1.4,
          height: cell * 1.4,
          child: Center(child: pieceImage(piece, cell * 1.25)),
        ),
      ),
      childWhenDragging: pieceImage(piece, size, opacity: 0.25),
      child: image,
    );
  }
}