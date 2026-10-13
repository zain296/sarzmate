import 'package:flutter/widgets.dart';

/// Keeps content at a comfortable width and centered on wide screens.
/// On a phone it changes nothing, because the screen is narrower than [maxWidth].
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ContentWidth({super.key, required this.child, this.maxWidth = 560});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}   