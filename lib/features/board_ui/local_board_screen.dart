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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Local Game')),
      body: Center(
        child: ChessBoard(
          controller: controller,
          boardColor: BoardColor.green,
          boardOrientation: PlayerColor.white,
        ),
      ),
    );
  }
}