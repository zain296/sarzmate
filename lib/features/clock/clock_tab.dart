import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/features/clock/clock_run_view.dart';
import 'package:sarzmate/features/clock/clock_setup_view.dart';

class ClockTab extends StatefulWidget {
  const ClockTab({super.key, required this.active});
  final bool active; // true while the Clock tab is the one on screen

  @override
  State<ClockTab> createState() => _ClockTabState();
}

class _ClockTabState extends State<ClockTab> {
  ClockConfig? _config; // null = show setup, otherwise the clock is running

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return ClockSetupView(onStart: (c) => setState(() => _config = c));
    }
    return ClockRunView(
      key: ValueKey(config),
      config: config,
      active: widget.active,
      onExit: () => setState(() => _config = null),
    );
  }
}