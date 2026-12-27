import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/puzzle.dart';
import 'package:sarzmate/data/models/puzzle_history.dart';
import 'package:sarzmate/features/puzzles/puzzle_play_screen.dart';

class PuzzlesScreen extends StatefulWidget {
  const PuzzlesScreen({super.key});

  @override
  State<PuzzlesScreen> createState() => _PuzzlesScreenState();
}

class _PuzzlesScreenState extends State<PuzzlesScreen> {
  int _tier = 0; // 0 All, 1 Beginner (<1000), 2 Tactical (1000-1200), 3 Hard (1200+)

  List<Puzzle> get _filteredPuzzles => switch (_tier) {
        1 => samplePuzzles.where((p) => p.rating < 1000).toList(),
        2 => samplePuzzles
            .where((p) => p.rating >= 1000 && p.rating < 1200)
            .toList(),
        3 => samplePuzzles.where((p) => p.rating >= 1200).toList(),
        _ => samplePuzzles,
      };

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final pool = _filteredPuzzles;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      child: ContentWidth(
        maxWidth: 480,
        child: Column(
          children: [
            const IconBox(Icons.extension_outlined, size: 76),
            const SizedBox(height: 20),
            Text('TACTICAL TRAINING', style: text.labelSmall),
            const SizedBox(height: 8),
            Text('Sharpen your tactics',
                textAlign: TextAlign.center, style: text.headlineMedium),
            const SizedBox(height: 10),
            Text(
              '${samplePuzzles.length} curated puzzles across forks, pins, discovered attacks, and mates.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<int>(
              valueListenable: PuzzleHistory.rating,
              builder: (context, rating, _) => ValueListenableBuilder<int>(
                valueListenable: PuzzleHistory.bestStreak,
                builder: (context, streak, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PillChip('Rating $rating'),
                    const SizedBox(width: 8),
                    PillChip('Best streak $streak'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedChoice(
              options: const ['All', 'Starter', 'Club', 'Master'],
              selected: _tier,
              onChanged: (i) => setState(() => _tier = i),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              child: PrimaryButton(
                label: 'Solve puzzles (${pool.length})',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PuzzlePlayScreen(puzzles: pool),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // History
            ValueListenableBuilder<List<PuzzleAttempt>>(
              valueListenable: PuzzleHistory.attempts,
              builder: (context, list, _) {
                final solved =
                    list.where((a) => a.outcome == PuzzleOutcome.solved).length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text('Puzzle history', style: text.titleLarge)),
                        PillChip('$solved solved'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (list.isEmpty)
                      AppCard(
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            'No puzzles yet. Your attempts will show here.',
                            style: text.bodySmall,
                          ),
                        ),
                      )
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < list.length && i < 20; i++) ...[
                              if (i > 0) Divider(height: 1, color: scheme.outline),
                              _row(context, list[i]),
                            ],
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, PuzzleAttempt a) {
    final text = Theme.of(context).textTheme;
    final (String label, Color color, IconData icon) = switch (a.outcome) {
      PuzzleOutcome.solved =>
        ('Solved', AppColors.success, Icons.check_circle_outline),
      PuzzleOutcome.failed => ('Failed', AppColors.lossRed, Icons.close),
      PuzzleOutcome.skipped => ('Skipped', AppColors.amber, Icons.skip_next),
    };
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.theme, style: text.titleMedium),
                Text('Rating ${a.rating} · ${_time(a.when)}',
                    style: text.bodySmall),
              ],
            ),
          ),
          Text(label, style: text.labelLarge?.copyWith(color: color)),
        ],
      ),
    );
  }
}
