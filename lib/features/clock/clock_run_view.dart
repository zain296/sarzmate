import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/game_clock.dart';

class ClockRunView extends StatefulWidget {
  const ClockRunView({
    super.key,
    required this.config,
    required this.onExit,
    required this.active,
  });
  final ClockConfig config;
  final VoidCallback onExit; // go back to the setup view
  final bool active;// go back to the setup view

  @override
  State<ClockRunView> createState() => _ClockRunViewState();
}

class _ClockRunViewState extends State<ClockRunView> {
  late final GameClock clock;
  String _active = 'w'; // whose turn it is: 'w' or 'b'
  bool _started = false;
  bool _paused = false;
  String? _flagged; // side that ran out of time
  int _wMoves = 0;
  int _bMoves = 0;

  @override
  void initState() {
    super.initState();
    clock = GameClock(
      minutes: widget.config.minutes,
      incrementSeconds: widget.config.increment,
      onFlag: _onFlag,
    );
  }
  /// When you leave the Clock tab the clock pauses. Tap Resume when you return.
  @override
  void didUpdateWidget(ClockRunView old) {
    super.didUpdateWidget(old);
    if (old.active && !widget.active && _started && !_paused && _flagged == null) {
      clock.pause();
      setState(() => _paused = true);
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  void _onFlag(String side) {
    if (!mounted) return;
    setState(() => _flagged = side);
    HapticFeedback.heavyImpact();
  }

  /// A player tapped their half. Only the side whose clock is ticking counts.
  void _tapPanel(String side) {
    if (!_started || _paused || _flagged != null || _active != side) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (side == 'w') {
        _wMoves++;
      } else {
        _bMoves++;
      }
      _active = side == 'w' ? 'b' : 'w';
    });
    clock.switchTo(_active);
  }

  /// The big middle button: Start -> Pause -> Resume (or Restart after a flag).
  void _startPause() {
    if (_flagged != null) {
      _reset();
    } else if (!_started) {
      setState(() => _started = true);
      clock.start(_active);
    } else if (_paused) {
      setState(() => _paused = false);
      clock.start(_active);
    } else {
      clock.pause();
      setState(() => _paused = true);
    }
  }

  void _reset() {
    clock.reset();
    setState(() {
      _active = 'w';
      _started = false;
      _paused = false;
      _flagged = null;
      _wMoves = 0;
      _bMoves = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = _flagged != null
        ? 'Restart'
        : !_started
        ? 'Start'
        : _paused
        ? 'Resume'
        : 'Pause';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _panel('b'),
          const SizedBox(height: 12),
          Row(
            children: [
              AppCard(
                onTap: widget.onExit,
                padding: EdgeInsets.zero,
                child: const SizedBox(
                    width: 48, height: 48, child: Icon(Icons.settings_outlined)),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: PrimaryButton(label: label, onPressed: _startPause)),
              const SizedBox(width: 10),
              AppCard(
                onTap: _reset,
                padding: EdgeInsets.zero,
                child: const SizedBox(
                    width: 48, height: 48, child: Icon(Icons.restart_alt)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _panel('w'),
        ],
      ),
    );
  }

  /// One player's half of the screen.
  Widget _panel(String side) {
    final text = Theme.of(context).textTheme;
    final isBlack = side == 'b';
    final bg = isBlack ? AppColors.clockBlackSide : AppColors.clockWhiteSide;
    final fg = isBlack ? Colors.white : AppColors.lightText;
    final fgSoft = isBlack ? Colors.white70 : AppColors.lightText.withValues(alpha: 0.6);
    final ms = isBlack ? clock.blackMs : clock.whiteMs;
    final moves = isBlack ? _bMoves : _wMoves;
    final isActive = _active == side && _flagged == null;

    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(isBlack ? 'Black' : 'White',
                  style: text.labelMedium?.copyWith(color: fg)),
              Text('$moves moves',
                  style: text.bodySmall?.copyWith(color: fgSoft)),
            ],
          ),
          Expanded(
            child: Center(
              // FittedBox shrinks the digits instead of overflowing.
              child: FittedBox(
                child: ValueListenableBuilder<int>(
                  valueListenable: ms,
                  builder: (context, value, _) => Text(
                    formatClock(value),
                    style: text.displayLarge?.copyWith(
                        color: _flagged == side ? Colors.white : fg),
                  ),
                ),
              ),
            ),
          ),
          Text('+${widget.config.increment}s increment',
              style: text.bodySmall?.copyWith(color: fgSoft)),
        ],
      ),
    );

    return Expanded(
      child: GestureDetector(
        onTap: () => _tapPanel(side),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          decoration: BoxDecoration(
            color: _flagged == side ? AppColors.lossRed : bg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isActive ? AppColors.amber : Colors.transparent,
              width: 2,
            ),
          ),
          // Black's half is upside down so the opponent can read it.
          child: isBlack ? RotatedBox(quarterTurns: 2, child: content) : content,
        ),
      ),
    );
  }
}