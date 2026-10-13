import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart';

class LocalBoardScreen extends StatefulWidget {
  const LocalBoardScreen({super.key});

  @override
  State<LocalBoardScreen> createState() => _LocalBoardScreenState();
}

class _LocalBoardScreenState extends State<LocalBoardScreen> {
  final ChessBoardController controller = ChessBoardController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _showResultDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              controller.resetBoard();
            },
            child: const Text('New Game'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Game'),
        actions: [
          IconButton(
            onPressed: controller.resetBoard,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ChessBoard(
          controller: controller,
          boardColor: BoardColor.green,
          boardOrientation: PlayerColor.white,
          onMove: () {
            if (controller.game.in_checkmate) {
              _showResultDialog('Checkmate!');
            } else if (controller.game.in_draw ||
                controller.game.in_stalemate) {
              _showResultDialog('Draw.');
            }
          },
        ),
      ),
    );
  }
}