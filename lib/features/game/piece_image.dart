import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Which piece set the app uses. One place to change it.
const pieceSet = 'merida';

/// A piece as a picture. [piece] is a FEN letter:
/// 'K' is the white king, 'p' is a black pawn.
Widget pieceImage(String piece, double size, {double opacity = 1}) {
  final isWhite = piece == piece.toUpperCase();
  final name = '${isWhite ? 'w' : 'b'}${piece.toUpperCase()}'; // wK, bP ...
  final image = SvgPicture.asset(
    'assets/pieces/$pieceSet/$name.svg',
    width: size,
    height: size,
  );
  return opacity < 1 ? Opacity(opacity: opacity, child: image) : image;
}