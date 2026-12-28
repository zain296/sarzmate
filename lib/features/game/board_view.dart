import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/features/game/piece_image.dart';

/// The interactive board. Give it a [ChessGame] and it does the rest.
/// No a-h / 1-8 labels on purpose. [radius] 0 gives square, edge-to-edge corners.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.game, this.radius = 10});
  final ChessGame game;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: the board repaints on its own, not with the clocks.
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          // Work these out ONCE per redraw. Before, each of the 64 squares
          // asked the game again, and every question builds a FEN string.
          final board = game.board;
          final checkedKing =
              game.inCheck ? (game.turn == 'w' ? 'K' : 'k') : null;
          final whiteMovable = game.canMovePiece('P');
          final blackMovable = game.canMovePiece('p');
          final selected = game.selected;
          final targetSet = game.targets.isEmpty
              ? const <String>{}
              : game.targets.toSet();
          final lastFrom = game.lastFrom;
          final lastTo = game.lastTo;

          return AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(builder: (context, constraints) {
              final cell = constraints.maxWidth / 8;
              // Every row and every square gets a fixed size, so a square
              // never shrinks or grows to fit its piece.
              return ClipRRect(
                borderRadius: BorderRadius.circular(radius),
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
                                child: _squareAt(
                                  board,
                                  r,
                                  c,
                                  cell,
                                  checkedKing,
                                  whiteMovable,
                                  blackMovable,
                                  selected,
                                  targetSet,
                                  lastFrom,
                                  lastTo,
                                ),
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
  Widget _squareAt(
    List<List<String>> board,
    int r,
    int c,
    double cell,
    String? checkedKing,
    bool whiteMovable,
    bool blackMovable,
    String? selected,
    Set<String> targetSet,
    String? lastFrom,
    String? lastTo,
  ) {
    final file = game.flipped ? 7 - c : c; // 0 = a ... 7 = h
    final rank = game.flipped ? r + 1 : 8 - r; // 1 ... 8
    final piece = board[8 - rank][file];
    final isWhitePiece = piece == piece.toUpperCase();
    final name = '${'abcdefgh'[file]}$rank';
    return _Square(
      game: game,
      name: name,
      piece: piece,
      dark: (file + rank) % 2 == 1, // a1 is a dark square
      cell: cell,
      isCheck: piece.isNotEmpty && piece == checkedKing,
      movable: piece.isNotEmpty && (isWhitePiece ? whiteMovable : blackMovable),
      isSelected: selected == name,
      isTarget: targetSet.contains(name),
      isLast: lastFrom == name || lastTo == name,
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
    required this.isCheck,
    required this.movable,
    required this.isSelected,
    required this.isTarget,
    required this.isLast,
  });

  final ChessGame game;
  final String name; // "e4"
  final String piece; // "" if empty
  final bool dark;
  final double cell;
  final bool isCheck; // the king of the side to move, while in check
  final bool movable; // the person can pick this piece up right now
  final bool isSelected;
  final bool isTarget;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    // Start from the board color and blend soft highlights over it.
    var bg = dark ? AppColors.boardDark : AppColors.boardLight;
    if (isLast) bg = Color.alphaBlend(const Color(0x66F2C94C), bg);
    if (isSelected) bg = Color.alphaBlend(const Color(0x99F2C94C), bg);
    if (isCheck) {
      bg = Color.alphaBlend(AppColors.lossRed.withValues(alpha: 0.6), bg);
    }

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
    if (!movable) return image; // not draggable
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