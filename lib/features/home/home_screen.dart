import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/puzzle_history.dart';
import 'package:sarzmate/features/home/date_label.dart';
import 'package:sarzmate/features/home/widgets/continue_card.dart';
import 'package:sarzmate/features/home/widgets/daily_games_section.dart';
import 'package:sarzmate/features/home/widgets/friends_section.dart';
import 'package:sarzmate/features/home/widgets/quick_play_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: ContentWidth(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero welcome card with live ratings strip
            ValueListenableBuilder<AppUser?>(
              valueListenable: CurrentUser.user,
              builder: (context, user, _) {
                final name = user?.firstName ?? 'Player';
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.gamePanel,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel(DateTime.now()),
                        style: text.labelSmall?.copyWith(color: Colors.white60),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ready to play, $name?',
                        style: text.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _statPill('Rapid', '${user?.rapidRating ?? 1200}', text),
                          const SizedBox(width: 8),
                          _statPill('Blitz', '${user?.blitzRating ?? 1200}', text),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ValueListenableBuilder<int>(
                              valueListenable: PuzzleHistory.bestStreak,
                              builder: (_, streak, _) =>
                                  _statPillContent('Streak', '$streak🔥', text),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Offline banner: only visible with no connection.
            ValueListenableBuilder<bool>(
              valueListenable: AppConnection.online,
              builder: (context, online, _) {
                if (online) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outline),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off, size: 18, color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "You're offline. Bots, practice, puzzles, the clock and LAN still work.",
                          style: text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const QuickPlayCard(),
            const SizedBox(height: 16),
            const ContinueCard(),
            const SizedBox(height: 20),
            const DailyGamesSection(),
            const SizedBox(height: 20),
            const FriendsSection(),
          ],
        ),
      ),
    );
  }

  Widget _statPill(String label, String value, TextTheme text) {
    return Expanded(child: _statPillContent(label, value, text));
  }

  Widget _statPillContent(String label, String value, TextTheme text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.gameCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: text.labelSmall?.copyWith(color: Colors.white60, fontSize: 10),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: text.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
