import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/features/home/date_label.dart';
import 'package:sarzmate/features/home/widgets/continue_card.dart';
import 'package:sarzmate/features/home/widgets/friends_section.dart';
import 'package:sarzmate/features/home/widgets/quick_play_card.dart';
import 'package:sarzmate/data/models/app_user.dart';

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
            Text(dateLabel(DateTime.now()), style: text.labelSmall),
            const SizedBox(height: 8),
            Text('Ready for your next move, ${CurrentUser.value?.firstName ?? 'friend'}?', style: text.headlineMedium),
            const SizedBox(height: 6),
            Text('Choose a mode and start playing.', style: text.bodySmall),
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
            const FriendsSection(),
          ],
        ),
      ),
    );
  }
}