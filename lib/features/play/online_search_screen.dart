import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class OnlineSearchScreen extends StatefulWidget {
  const OnlineSearchScreen({super.key, required this.minutes, this.friend});
  final int minutes;
  final Friend? friend;

  @override
  State<OnlineSearchScreen> createState() => _OnlineSearchScreenState();
}

// SingleTickerProviderStateMixin lets this screen own an animation.
class _OnlineSearchScreenState extends State<OnlineSearchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _timer;
  int? _countdown; // null = still searching, otherwise seconds until start

  String get _opponent => widget.friend?.name ?? 'Online Opponent';
  String get _opponentRating =>
      fmtRating(widget.friend?.rating ?? (CurrentUser.value?.rapidRating ?? 1200));

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(); // value goes 0 -> 1, then starts again

    // Fake: an opponent is "found" (a friend accepts a little faster).
    _timer = Timer(Duration(seconds: widget.friend == null ? 3 : 2), _found);
  }

  void _found() {
    if (!mounted) return;
    setState(() => _countdown = 3);
    // Count 3, 2, 1, then open the game. The clocks start only after that.
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (_countdown ?? 1) - 1;
      if (left <= 0) {
        t.cancel();
        _startGame();
      } else {
        setState(() => _countdown = left);
      }
    });
  }

  void _startGame() {
    if (!mounted) return;
    final user = CurrentUser.value;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: GameConfig(
            label: widget.friend == null ? 'RATED GAME' : 'FRIEND GAME',
            title: 'Online game',
            whiteName: user?.firstName ?? 'You',
            whiteSub: user != null ? '${user.rapidRating}' : 'Guest',
            blackName: _opponent,
            blackSub: _opponentRating,
            vsBot: true,
            minutes: widget.minutes,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final countdown = _countdown;

    return Scaffold(
      appBar: AppBar(title: const Text('Play online')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: countdown == null
              ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 170,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final t = _pulse.value;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // The growing, fading ring.
                        Container(
                          width: 80 + 90 * t,
                          height: 80 + 90 * t,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.primary
                                .withValues(alpha: 0.2 * (1 - t)),
                          ),
                        ),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle),
                          child: Icon(Icons.people_outline,
                              color: scheme.onPrimary, size: 32),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Text(
                widget.friend == null
                    ? 'Finding an opponent…'
                    : 'Waiting for ${widget.friend!.name} to accept…',
                textAlign: TextAlign.center,
                style: text.titleLarge,
              ),
              const SizedBox(height: 8),
              PillChip('${widget.minutes} min game'),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          )
          // Match found: show both players and a short countdown.
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('MATCH FOUND', style: text.labelSmall),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(children: [
                    InitialsBadge(CurrentUser.value?.firstName ?? 'You',
                        size: 64, round: true),
                    const SizedBox(height: 8),
                    Text(CurrentUser.value?.firstName ?? 'You',
                        style: text.titleMedium),
                    Text(
                      CurrentUser.value != null
                          ? '${CurrentUser.value!.rapidRating}'
                          : 'Guest',
                      style: text.bodySmall,
                    ),
                  ]),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text('vs', style: text.titleLarge),
                  ),
                  Column(children: [
                    InitialsBadge(_opponent, size: 64, round: true),
                    const SizedBox(height: 8),
                    Text(_opponent, style: text.titleMedium),
                    Text(_opponentRating, style: text.bodySmall),
                  ]),
                ],
              ),
              const SizedBox(height: 28),
              Text('Starting in $countdown…', style: text.headlineMedium),
              const SizedBox(height: 8),
              PillChip('${widget.minutes} min game'),
            ],
          ),
        ),
      ),
    );
  }
}