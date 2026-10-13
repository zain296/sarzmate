import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Side length of the square board that fits the free space.
/// A plain function, so we can test it with numbers.
double boardSideFor({
  required double maxWidth,
  required double maxHeight,
  double reservedHeight = 0, // space other widgets need (clocks, buttons)
  double maxSide = 640, // never grow beyond a comfortable size
}) {
  final freeHeight = maxHeight - reservedHeight;
  final side = math.min(maxWidth, freeHeight);
  if (side <= 0) return 0;
  return math.min(side, maxSide);
}

/// Puts [child] in a centered square as big as the space allows.
class BoardArea extends StatelessWidget {
  final Widget child;
  final double reservedHeight;

  const BoardArea({super.key, required this.child, this.reservedHeight = 0});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = boardSideFor(
          maxWidth: constraints.maxWidth,
          maxHeight: constraints.maxHeight,
          reservedHeight: reservedHeight,
        );
        return Center(
          child: SizedBox(width: side, height: side, child: child),
        );
      },
    );
  }
}