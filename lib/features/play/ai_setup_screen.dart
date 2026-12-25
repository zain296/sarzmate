import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class _Level {
  const _Level(this.name, this.caption);
  final String name;
  final String caption;
}

const _levels = [
  _Level('Beginner', 'Relaxed, makes plenty of mistakes'),
  _Level('Casual', 'Plays sensibly but misses tactics'),
  _Level('Intermediate', 'A solid club-level opponent'),
  _Level('Advanced', 'Rarely blunders, punishes errors'),
  _Level('Master', 'Plays close to its best'),
];

class AiSetupScreen extends StatefulWidget {
  const AiSetupScreen({super.key});

  @override
  State<AiSetupScreen> createState() => _AiSetupScreenState();
}

class _AiSetupScreenState extends State<AiSetupScreen> {
  int _level = 2;
  int _color = 0; // 0 white, 1 black, 2 random

  void _start() {
    final side = _color == 2
        ? (Random().nextBool() ? 'w' : 'b')
        : (_color == 0 ? 'w' : 'b');
    final level = _levels[_level].name;
    final youWhite = side == 'w';

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          // No minutes: games against the AI have no clock.
          config: GameConfig(
            label: 'VS COMPUTER',
            title: '$level bot',
            whiteName: youWhite ? 'Diya' : 'SarzBot',
            whiteSub: youWhite ? '1,248' : level,
            blackName: youWhite ? 'SarzBot' : 'Diya',
            blackSub: youWhite ? level : '1,248',
            vsBot: true,
            youSide: side,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Play with AI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DIFFICULTY', style: text.labelSmall),
              const SizedBox(height: 10),
              for (var i = 0; i < _levels.length; i++) ...[
                AppCard(
                  onTap: () => setState(() => _level = i),
                  padding: const EdgeInsets.all(14),
                  borderColor: i == _level ? scheme.primary : null,
                  borderWidth: i == _level ? 1.5 : 1,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_levels[i].name, style: text.titleMedium),
                            Text(_levels[i].caption, style: text.bodySmall),
                          ],
                        ),
                      ),
                      if (i == _level)
                        Icon(Icons.check_circle, color: scheme.primary),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              Text('PLAY AS', style: text.labelSmall),
              const SizedBox(height: 10),
              SegmentedChoice(
                options: const ['White', 'Black', 'Random'],
                selected: _color,
                onChanged: (i) => setState(() => _color = i),
              ),
              const SizedBox(height: 16),
              Text(
                'Demo: until the real engine is connected (Phase 6), the bot plays random legal moves at every difficulty.',
                style: text.bodySmall,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                  label: 'Start game', icon: Icons.arrow_forward, onPressed: _start),
            ],
          ),
        ),
      ),
    );
  }
}