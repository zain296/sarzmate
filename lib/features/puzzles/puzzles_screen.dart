import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/puzzle_history.dart';
import 'package:sarzmate/features/puzzles/puzzle_play_screen.dart';

class PuzzlesScreen extends StatelessWidget {
  const PuzzlesScreen({super.key});

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      child: ContentWidth(
        maxWidth: 480,
        child: Column(
          children: [
            const IconBox(Icons.extension_outlined, size: 76),
            const SizedBox(height: 20),
            Text('DAILY TRAINING', style: text.labelSmall),
            const SizedBox(height: 8),
            Text('Sharpen your tactics',
                textAlign: TextAlign.center, style: text.headlineMedium),
            const SizedBox(height: 10),
            Text(
              'Solve curated positions, build your streak, and watch your puzzle rating climb.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 220,
              child: PrimaryButton(
                label: 'Explore puzzles',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PuzzlePlayScreen()),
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
                        Expanded(child: Text('Puzzle history', style: text.titleLarge)),
                        PillChip('$solved solved'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (list.isEmpty)
                      AppCard(
                        child: SizedBox(
                          width: double.infinity,
                          child: Text('No puzzles yet. Your attempts will show here.',
                              style: text.bodySmall),
                        ),
                      )
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < list.length; i++) ...[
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
      PuzzleOutcome.solved => ('Solved', AppColors.success, Icons.check_circle_outline),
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
                Text('Rating ${a.rating} · ${_time(a.when)}', style: text.bodySmall),
              ],
            ),
          ),
          Text(label, style: text.labelLarge?.copyWith(color: color)),
        ],
      ),
    );
  }
}