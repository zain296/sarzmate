import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/history/all_matches_screen.dart';
import 'package:sarzmate/features/history/match_detail_screen.dart';
import 'package:sarzmate/features/history/match_row.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    // The week's numbers are computed from the list, not typed in.
    final games = fakeMatches;
    final wins = games.where((m) => m.result == MatchResult.won).length;
    final draws = games.where((m) => m.result == MatchResult.draw).length;
    final losses = games.where((m) => m.result == MatchResult.lost).length;
    final winRate = games.isEmpty ? 0 : (wins * 100 / games.length).round();
    final change = games.fold<int>(0, (sum, m) => sum + m.ratingChange);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: ContentWidth(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR GAMES', style: text.labelSmall),
                      const SizedBox(height: 6),
                      Text('History', style: text.headlineMedium),
                    ],
                  ),
                ),
                const PillChip('42 games'),
              ],
            ),
            const SizedBox(height: 16),

            // Performance card
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('THIS WEEK', style: text.labelSmall),
                            const SizedBox(height: 6),
                            Text('Your performance', style: text.titleLarge),
                          ],
                        ),
                      ),
                      PillChip(deltaLabel(change)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Center(child: StatBlock('${games.length}', 'Games'))),
                      const SizedBox(height: 32, child: VerticalDivider(width: 1)),
                      Expanded(child: Center(child: StatBlock('$winRate%', 'Win rate'))),
                      const SizedBox(height: 32, child: VerticalDivider(width: 1)),
                      const Expanded(child: Center(child: StatBlock('1,248', 'Rating'))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Win / draw / loss bar. Each part's width = its count.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          if (wins > 0)
                            Expanded(flex: wins, child: Container(color: scheme.primary)),
                          if (draws > 0)
                            Expanded(flex: draws, child: Container(color: AppColors.amber)),
                          if (losses > 0)
                            Expanded(flex: losses, child: Container(color: Colors.grey.shade400)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _legend(scheme.primary, '$wins wins', text),
                      _legend(AppColors.amber, '$draws draw', text),
                      _legend(Colors.grey.shade400, '$losses losses', text),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Two small cards
            const Row(
              children: [
                Expanded(child: _SmallStat(label: 'Best streak', value: '4 wins')),
                SizedBox(width: 12),
                Expanded(child: _SmallStat(label: 'Best rating', value: '1,291')),
              ],
            ),
            const SizedBox(height: 20),

            // Recent matches
            Row(
              children: [
                Expanded(child: Text('Recent matches', style: text.titleLarge)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AllMatchesScreen()),
                  ),
                  child: Text('View all',
                      style: text.labelMedium?.copyWith(color: scheme.primary)),
                ),
              ],
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outline),
                    MatchRow(
                      match: games[i],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => MatchDetailScreen(match: games[i])),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label, TextTheme text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: text.bodySmall),
    ],
  );
}

class _SmallStat extends StatelessWidget {
  const _SmallStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.bodySmall),
            const SizedBox(height: 4),
            Text(value, style: text.headlineSmall),
          ],
        ),
      ),
    );
  }
}