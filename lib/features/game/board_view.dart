import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/core/chess_game.dart';

const _glyphs = {
  'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞', 'P': '♟',
};

/// The text symbol for a piece letter. "\uFE0E" stops Android from
/// turning the pawn into a colorful emoji.
String pieceGlyph(String piece) => '${_glyphs[piece.toUpperCase()]!}\uFE0E';

/// A piece as a Text widget: white pieces get a dark outline-like shadow.
Widget pieceWidget(String piece, double size, {double opacity = 1}) {
  final isWhite = piece == piece.toUpperCase();
  const ink = Color(0xFF14201B);
  return Text(
    pieceGlyph(piece),
    style: TextStyle(
      fontSize: size,
      height: 1,
      color: (isWhite ? Colors.white : ink).withValues(alpha: opacity),
      shadows: isWhite
          ? const [Shadow(color: ink, blurRadius: 2), Shadow(color: ink, blurRadius: 1)]
          : null,
    ),
  );
}

/// The interactive board. Give it a [ChessGame] and it does the rest.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.game});
  final ChessGame game;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: the board is redrawn on its own, not with the clocks.
    return RepaintBoundary(
      // ListenableBuilder rebuilds this part whenever the game changes.
      child: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final board = game.board;
          return AspectRatio(
            aspectRatio: 1, // always a perfect square
            child: LayoutBuilder(builder: (context, constraints) {
              final cell = constraints.maxWidth / 8;
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  children: [
                    for (var r = 0; r < 8; r++)
                      Expanded(
                        child: Row(
                          children: [
                            for (var c = 0; c < 8; c++)
                              Expanded(child: _squareAt(board, r, c, cell)),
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

  /// Row r, column c on screen -> which square of the board is it?
  Widget _squareAt(List<List<String>> board, int r, int c, double cell) {
    final file = game.flipped ? 7 - c : c; // 0 = a ... 7 = h
    final rank = game.flipped ? r + 1 : 8 - r; // 1 ... 8
    final name = '${'abcdefgh'[file]}$rank';
    return _Square(
      game: game,
      name: name,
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

    // Square color, with an amber tint for highlights.
    final base = dark ? AppColors.boardDark : AppColors.boardLight;
    var bg = base;
    if (isLast) bg = Color.alphaBlend(AppColors.amber.withValues(alpha: 0.35), base);
    if (isSelected) bg = Color.alphaBlend(AppColors.amber.withValues(alpha: 0.6), base);

    // A DragTarget accepts a dropped piece. The GestureDetector handles taps.
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => game.dropMove(details.data, name),
      builder: (context, candidate, rejected) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => game.tapSquare(name),
        child: Container(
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

  /// A dot on an empty target square, a ring around a piece you can capture.
  Widget _targetMark() {
    final mark = Colors.black.withValues(alpha: 0.25);
    if (piece.isEmpty) {
      return Container(
        width: cell * 0.3,
        height: cell * 0.3,
        decoration: BoxDecoration(color: mark, shape: BoxShape.circle),
      );
    }
    return Container(
      width: cell * 0.92,
      height: cell * 0.92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: mark, width: cell * 0.08),
      ),
    );
  }

  Widget _piece() {
    final glyph = pieceWidget(piece, cell * 0.78);
    if (!game.canMovePiece(piece)) return glyph; // not draggable
    return Draggable<String>(
      data: name, // what the DragTarget receives: the square we came from
      onDragStarted: () => game.select(name), // show legal moves while dragging
      feedback: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          width: cell * 1.3,
          height: cell * 1.3,
          child: Center(child: pieceWidget(piece, cell * 1.1)),
        ),
      ),
      childWhenDragging: pieceWidget(piece, cell * 0.78, opacity: 0.25),
      child: glyph,
    );
  }
}