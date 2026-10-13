import 'package:flutter_test/flutter_test.dart';
import 'package:sarzmate/app/responsive/board_size.dart';

void main() {
  test('portrait phone: width limits the board', () {
    expect(boardSideFor(maxWidth: 360, maxHeight: 800, reservedHeight: 300), 360);
  });

  test('landscape: height limits the board', () {
    expect(boardSideFor(maxWidth: 800, maxHeight: 400, reservedHeight: 100), 300);
  });

  test('the board stops growing on very large screens', () {
    expect(boardSideFor(maxWidth: 1200, maxHeight: 1200), 640);
  });

  test('no room left gives zero, never a negative size', () {
    expect(boardSideFor(maxWidth: 360, maxHeight: 200, reservedHeight: 300), 0);
  });
}