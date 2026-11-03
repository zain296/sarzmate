import 'package:flutter/material.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/features/game/piece_image.dart';

class PiecesPreview extends StatelessWidget {
  const PiecesPreview({super.key});

  static const _types = ['K', 'Q', 'R', 'B', 'N', 'P'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pieces preview')),
      body: Column(
        children: [
          for (final white in [true, false])
            Row(
              children: [
                for (var i = 0; i < _types.length; i++)
                  Expanded(
                    child: Container(
                      height: 64,
                      alignment: Alignment.center,
                      color: i.isEven ? AppColors.boardLight : AppColors.boardDark,
                      child: pieceImage(
                        white ? _types[i] : _types[i].toLowerCase(),
                        52,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}