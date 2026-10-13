import 'package:flutter/widgets.dart';

/// Screen width classes (Material 3 convention).
enum SizeClass { compact, medium, expanded }

/// Decides the size class from a width in dp.
/// It is a plain function so we can test it without a screen.
SizeClass sizeClassFor(double width) {
  if (width < 600) return SizeClass.compact;
  if (width < 840) return SizeClass.medium;
  return SizeClass.expanded;
}

/// Lets any screen write `context.sizeClass`.
extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  SizeClass get sizeClass => sizeClassFor(screenWidth);

  /// True on anything wider than a phone in portrait.
  bool get isWide => sizeClass != SizeClass.compact;
}