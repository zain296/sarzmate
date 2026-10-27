import 'package:flutter/material.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/features/game/game_screen.dart';
import 'package:sarzmate/features/play/ai_setup_screen.dart';
import 'package:sarzmate/features/play/lan_screen.dart';
import 'package:sarzmate/features/play/online_search_screen.dart';

class QuickPlayCard extends StatelessWidget {
  const QuickPlayCard({
    super.key,
    required this.timeIndex,
    required this.onTimeChanged,
  });

  final int timeIndex;
  final ValueChanged<int> onTimeChanged;

  static const _minutesFor = [1, 5, 10];
  int get minutes => _minutesFor[timeIndex];

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // Rebuild when the connection changes, to disable "Play online".
    return ValueListenableBuilder<bool>(
      valueListenable: AppConnection.online,
      builder: (context, online, _) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('QUICK PLAY', style: text.labelSmall),
                const Spacer(),
                if (online) const PillChip('312 online', dot: true),
              ],
            ),
            const SizedBox(height: 8),
            Text('Start a new game', style: text.titleLarge),
            const SizedBox(height: 14),

            _ModeTile(
              icon: Icons.people_outline,
              title: 'Play online',
              caption: online
                  ? 'Find a rated opponent'
                  : 'Needs an internet connection',
              featured: true,
              onTap: online
                  ? () => _open(context, OnlineSearchScreen(minutes: minutes))
                  : null,
            ),
            const SizedBox(height: 10),
            _ModeTile(
              icon: Icons.smart_toy_outlined,
              title: 'Play with AI',
              caption: 'Choose your difficulty',
              onTap: () => _open(context, AiSetupScreen(minutes: minutes)),
            ),
            const SizedBox(height: 10),
            _ModeTile(
              icon: Icons.grid_view_rounded,
              title: 'Play by yourself',
              caption: 'Practice moves for both sides',
              onTap: () => _open(
                context,
                GameScreen(
                  config: GameConfig(
                    label: 'SELF PRACTICE',
                    title: 'Practice board',
                    whiteName: 'Diya',
                    whiteSub: '1,248 rating',
                    blackName: 'Black side',
                    blackSub: 'Move either color',
                    practice: true,
                    minutes: minutes,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _ModeTile(
              icon: Icons.wifi,
              title: 'Play on LAN',
              caption: 'Connect nearby on the same Wi-Fi',
              onTap: () => _open(context, LanScreen(minutes: minutes)),
            ),

            const SizedBox(height: 16),
            Divider(color: scheme.outline),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.schedule, size: 16, color: text.bodySmall?.color),
                const SizedBox(width: 6),
                Text('Time control', style: text.bodySmall),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedChoice(
              options: const ['1 min', '5 min', '10 min'],
              selected: timeIndex,
              onChanged: onTimeChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// One row: icon box, title, caption, arrow. [featured] adds a green border.
class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.title,
    required this.caption,
    required this.onTap,
    this.featured = false,
  });

  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback? onTap; // null = disabled
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        borderColor: featured ? scheme.primary : null,
        borderWidth: featured ? 1.5 : 1,
        child: Row(
          children: [
            IconBox(icon, size: 38, filled: featured),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  Text(caption, style: text.bodySmall),
                ],
              ),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                  color: iconTint(context), shape: BoxShape.circle),
              child: Icon(
                featured ? Icons.arrow_forward : Icons.chevron_right,
                size: 15,
                color: scheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}