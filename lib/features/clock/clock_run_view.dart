import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_settings.dart';
import 'package:sarzmate/core/app_sound.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/features/clock/clock_mode.dart';

/// The running chess clock. It takes over the whole screen: the shell hides
/// its bars while this view is open (see ClockMode).
///
/// No millisecond digits. Instead each side shows:
///  - a bar along the edge that drains as the total time runs out, and
///  - ten small segments that fill up during every second (tenths of a second).
class ClockRunView extends StatefulWidget {
  const ClockRunView({
    super.key,
    required this.config,
    required this.onExit,
    required this.active,
  });

  final ClockConfig config;
  final VoidCallback onExit; // go back to the setup view
  final bool active; // true while the Clock tab is the one on screen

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

  // The last whole second we beeped for, so we beep once per second.
  int _lastWhiteSec = -1;
  int _lastBlackSec = -1;

  int get _totalMs => widget.config.minutes * 60000;

  @override
  void initState() {
    super.initState();
    clock = GameClock(
      minutes: widget.config.minutes,
      incrementSeconds: widget.config.increment,
      onFlag: _onFlag,
    );
    clock.whiteMs.addListener(_onWhiteTick);
    clock.blackMs.addListener(_onBlackTick);

    // Go full screen after this frame (not while the tree is being built).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ClockMode.enter(this, _handleBack);
    });
  }

  /// When you leave the Clock tab the clock pauses. Tap Resume when you return.
  @override
  void didUpdateWidget(ClockRunView old) {
    super.didUpdateWidget(old);
    if (old.active &&
        !widget.active &&
        _started &&
        !_paused &&
        _flagged == null) {
      _pauseClock();
    }
  }

  @override
  void dispose() {
    clock.whiteMs.removeListener(_onWhiteTick);
    clock.blackMs.removeListener(_onBlackTick);
    clock.dispose();
    ClockMode.leaveAfterFrame(this);
    super.dispose();
  }

  // ---------- Sounds and low-time beeps ----------

  void _onWhiteTick() => _watchLowTime('w', clock.whiteMs.value);
  void _onBlackTick() => _watchLowTime('b', clock.blackMs.value);

  /// One beep per second during the last 10 seconds of the side to move.
  void _watchLowTime(String side, int ms) {
    if (!_started || _paused || _flagged != null || _active != side) return;
    final sec = (ms / 1000).ceil();
    final last = side == 'w' ? _lastWhiteSec : _lastBlackSec;
    if (sec == last) return;
    if (side == 'w') {
      _lastWhiteSec = sec;
    } else {
      _lastBlackSec = sec;
    }
    if (sec > 0 && sec <= 10) AppSound.low();
  }

  void _onFlag(String side) {
    if (!mounted) return;
    setState(() => _flagged = side);
    HapticFeedback.heavyImpact();
    AppSound.end();
  }

  // ---------- Actions ----------

  /// A player tapped their half. Only the side whose clock is ticking counts.
  void _tapPanel(String side) {
    if (!_started || _paused || _flagged != null || _active != side) return;
    HapticFeedback.lightImpact();
    AppSound.tap();
    _lastWhiteSec = -1;
    _lastBlackSec = -1;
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

  void _pauseClock() {
    clock.pause();
    setState(() => _paused = true);
  }

  /// The big middle button: Start -> Pause -> Resume (or Restart after a flag).
  void _startPause() {
    AppSound.tap();
    if (_flagged != null) {
      _reset();
    } else if (!_started) {
      setState(() => _started = true);
      clock.start(_active);
    } else if (_paused) {
      setState(() => _paused = false);
      clock.start(_active);
    } else {
      _pauseClock();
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
      _lastWhiteSec = -1;
      _lastBlackSec = -1;
    });
  }

  /// Leave the clock: show the bars again and go back to the setup view.
  void _exit() {
    ClockMode.leave(this);
    widget.onExit();
  }

  /// Android Back button, or the X button.
  Future<void> _handleBack() async {
    final running = _started && _flagged == null;
    if (!running) {
      _exit();
      return;
    }

    final wasPaused = _paused;
    if (!wasPaused) _pauseClock(); // never keep ticking behind a dialog

    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave the clock?'),
        content: const Text('The current game clock will be stopped.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (leave == true) _exit();
    // If the user stays, the clock stays paused. They tap Resume.
  }

  // ---------- Building the screen ----------

  @override
  Widget build(BuildContext context) {
    final label = _flagged != null
        ? 'Restart'
        : !_started
        ? 'Start'
        : _paused
        ? 'Resume'
        : 'Pause';

    return SafeArea(
      top: false, // the shell already keeps the top clear
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _panel('b'),
            const SizedBox(height: 10),
            Row(
              children: [
                _iconButton(Icons.close, 'Leave clock', _handleBack),
                const SizedBox(width: 10),
                ValueListenableBuilder<bool>(
                  valueListenable: AppSettings.sounds,
                  builder: (context, on, _) => _iconButton(
                    on ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                    on ? 'Mute sounds' : 'Unmute sounds',
                        () => AppSettings.sounds.value = !on,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(label: label, onPressed: _startPause),
                ),
                const SizedBox(width: 10),
                _iconButton(Icons.restart_alt, 'Restart', _reset),
              ],
            ),
            const SizedBox(height: 10),
            _panel('w'),
          ],
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: AppCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: SizedBox(width: 48, height: 48, child: Icon(icon)),
      ),
    );
  }

  /// One player's half of the screen.
  Widget _panel(String side) {
    final text = Theme.of(context).textTheme;
    final isBlack = side == 'b';
    final bg = isBlack ? AppColors.clockBlackSide : AppColors.clockWhiteSide;
    final fg = isBlack ? Colors.white : AppColors.lightText;
    final fgSoft = fg.withValues(alpha: 0.65);
    final ms = isBlack ? clock.blackMs : clock.whiteMs;
    final moves = isBlack ? _bMoves : _wMoves;

    final isTurn = _active == side && _flagged == null;
    final ticking = _started && !_paused && isTurn;
    final flagged = _flagged == side;
    // The side that is waiting is a little dimmer, so the turn is obvious.
    final dim = _paused || (_started && !isTurn && _flagged == null);
    final inc = widget.config.increment;

    final content = Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isBlack ? 'BLACK' : 'WHITE',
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
                      builder: (context, value, _) {
                        // Last 10 seconds: the digits change color.
                        final low = _started && value <= 10000;
                        final color = flagged
                            ? Colors.white
                            : low
                            ? (isBlack ? AppColors.amber : AppColors.lossRed)
                            : fg;
                        return Text(
                          formatClock(value),
                          style: text.displayLarge?.copyWith(color: color),
                        );
                      },
                    ),
                  ),
                ),
              ),
              _Tenths(ms: ms, color: fg, enabled: ticking),
              const SizedBox(height: 8),
              Text(
                inc > 0 ? '+${inc}s increment' : 'No increment',
                style: text.bodySmall?.copyWith(color: fgSoft),
              ),
            ],
          ),
        ),
        // The bar along the outer edge: total time left.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _DrainBar(ms: ms, totalMs: _totalMs, base: fg),
        ),
      ],
    );

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapPanel(side),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: dim ? 0.72 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: double.infinity,
            decoration: BoxDecoration(
              color: flagged ? AppColors.lossRed : bg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: (isTurn && _started) ? AppColors.amber : Colors.transparent,
                width: 3,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              // Black's half is upside down so the opponent can read it.
              child: isBlack
                  ? RotatedBox(quarterTurns: 2, child: content)
                  : content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ten small segments that fill during every second: a tenth of a second
/// per segment. It is the "milliseconds" display without any digits.
class _Tenths extends StatelessWidget {
  const _Tenths({required this.ms, required this.color, required this.enabled});

  final ValueNotifier<int> ms;
  final Color color;
  final bool enabled; // only the side whose clock is ticking animates

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ms,
      builder: (context, value, _) {
        final r = value % 1000; // milliseconds left in the current second
        final filled = !enabled ? 0 : (r == 0 ? 0 : 10 - (r ~/ 100));
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 10; i++)
              Container(
                width: 14,
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: i < filled ? 0.9 : 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A thin bar along the edge of the panel that shrinks as time runs out.
class _DrainBar extends StatelessWidget {
  const _DrainBar({
    required this.ms,
    required this.totalMs,
    required this.base,
  });

  final ValueNotifier<int> ms;
  final int totalMs;
  final Color base;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: ms,
      builder: (context, value, _) {
        final fraction =
        totalMs <= 0 ? 0.0 : (value / totalMs).clamp(0.0, 1.0).toDouble();
        final Color color;
        if (value <= 10000) {
          color = AppColors.lossRed;
        } else if (fraction <= 0.2) {
          color = AppColors.amber;
        } else {
          color = base.withValues(alpha: 0.55);
        }
        return SizedBox(
          height: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(color: base.withValues(alpha: 0.12)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        );
      },
    );
  }
}