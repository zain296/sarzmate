import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The SarzMate logo mark, loaded from the exported SVG.
/// The light and dark versions come from the design files.
class SarzLogo extends StatelessWidget {
  final double size;

  const SarzLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final path = isLight
        ? 'assets/images/logo/sarzmate_mark_light.svg'
        : 'assets/images/logo/sarzmate_mark_dark.svg';

    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      semanticsLabel: 'SarzMate logo',
    );
  }
}