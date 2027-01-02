import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/game_clock.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/online_game_repository.dart';
import 'package:sarzmate/features/play/online_game_screen.dart';
import 'package:sarzmate/features/play/online_search_screen.dart';

/// Displays active 1-day-per-move Daily online games above the Friends section.
class DailyGamesSection extends StatelessWidget {
  const DailyGamesSection({super.key});

  void _openGame(BuildContext context, ActiveDailyGameItem item) {
    final user = CurrentUser.value;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnlineGameScreen(
          initialGame: item.game,
          mySide: item.mySide,
          myName: user?.firstName ?? 'You',
          myRating: user?.rapidRating ?? 1200,
          opponentName: item.opponentName,
          opponentRating: item.opponentRating,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<List<ActiveDailyGameItem>>(
      valueListenable: DailyGamesStore.games,
      builder: (context, games, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Daily games', style: text.titleLarge)),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OnlineSearchScreen(minutes: 1440),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: const Text('New daily'),
                ),
              ],
            ),
            if (games.isEmpty)
              AppCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OnlineSearchScreen(minutes: 1440),
                  ),
                ),
                child: Row(
                  children: [
                    const IconBox(Icons.calendar_today_outlined, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('1 day per move', style: text.titleMedium),
                          Text(
                            'No active daily games yet. Tap to start one.',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 14),
                  ],
                ),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < games.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: scheme.outline),
                      InkWell(
                        onTap: () => _openGame(context, games[i]),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              InitialsBadge(games[i].opponentName, size: 38),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      games[i].opponentName,
                                      style: text.titleMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${games[i].game.moves.length} moves · '
                                      '${formatClock(games[i].game.remainingMsFor(games[i].mySide), isDaily: true)} left',
                                      style: text.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: games[i].isMyTurn
                                      ? AppColors.success.withValues(alpha: 0.16)
                                      : scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  games[i].isMyTurn ? 'Your turn' : 'Waiting',
                                  style: text.labelSmall?.copyWith(
                                    color: games[i].isMyTurn
                                        ? AppColors.success
                                        : text.bodySmall?.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
