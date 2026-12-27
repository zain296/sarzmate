import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Which piece set the app uses. One place to change it.
const pieceSet = 'merida';

const _pieceCodes = [
  'wP', 'wN', 'wB', 'wR', 'wQ', 'wK',
  'bP', 'bN', 'bB', 'bR', 'bQ', 'bK',
];

bool _precached = false;

/// Preloads all 12 chess piece SVGs into [svg.cache] so moving or dragging
/// pieces on web and mobile never stalls decoding vector assets.
Future<void> precachePieceSvgs() async {
  if (_precached) return;
  _precached = true;
  await Future.wait(
    _pieceCodes.map((code) async {
      try {
        final loader = SvgAssetLoader('assets/pieces/$pieceSet/$code.svg');
        await svg.cache.putIfAbsent(
          loader.cacheKey(null),
          () => loader.loadBytes(null),
        );
      } catch (_) {
        // Ignore in headless tests without asset bundles.
      }
    }),
  );
}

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
