import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class OnlineSearchScreen extends StatefulWidget {
  const OnlineSearchScreen({super.key, required this.minutes});
  final int minutes;

  @override
  State<OnlineSearchScreen> createState() => _OnlineSearchScreenState();
}

// SingleTickerProviderStateMixin lets this screen own an animation.
class _OnlineSearchScreenState extends State<OnlineSearchScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Repeats forever: value goes 0 -> 1, then starts again.
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();

    // Fake: after 3 seconds an opponent is "found".
    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameScreen(
            config: GameConfig(
              label: 'RATED GAME',
              title: 'Online game',
              whiteName: 'Diya',
              whiteSub: '1,248 rating',
              blackName: 'sara_knight',
              blackSub: '1,265 rating',
              vsBot: true, // fake opponent
              minutes: widget.minutes,
            ),
          ),
        ),
      );
    });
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

    return Scaffold(
      appBar: AppBar(title: const Text('Play online')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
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
                            color: scheme.primary.withValues(alpha: 0.2 * (1 - t)),
                          ),
                        ),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                              color: scheme.primary, shape: BoxShape.circle),
                          child: Icon(Icons.people_outline,
                              color: scheme.onPrimary, size: 32),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Text('Finding an opponent…', style: text.titleLarge),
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
          ),
        ),
      ),
    );
  }
}