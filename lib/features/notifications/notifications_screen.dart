import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/notifications_store.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  String _timeLabel(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  IconData _iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.game => Icons.emoji_events_outlined,
        NotificationKind.friend => Icons.people_outline,
        NotificationKind.puzzle => Icons.extension_outlined,
        NotificationKind.system => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          ValueListenableBuilder<List<AppNotification>>(
            valueListenable: NotificationsStore.items,
            builder: (context, items, _) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: NotificationsStore.markAllRead,
                    child: const Text('Read all'),
                  ),
                  IconButton(
                    tooltip: 'Clear all',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: NotificationsStore.clear,
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: ContentWidth(
        maxWidth: 560,
        child: ValueListenableBuilder<List<AppNotification>>(
          valueListenable: NotificationsStore.items,
          builder: (context, items, _) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const IconBox(Icons.notifications_none, size: 64),
                      const SizedBox(height: 14),
                      Text('No notifications yet', style: text.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        'Game results, puzzle streaks, and friend activity will show up here.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = items[i];
                return AppCard(
                  onTap: () => NotificationsStore.markRead(n.id),
                  borderColor: n.read ? null : scheme.primary,
                  borderWidth: n.read ? 1 : 1.3,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBox(_iconFor(n.kind), size: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(n.title, style: text.titleMedium),
                                ),
                                if (!n.read)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(n.body, style: text.bodySmall),
                            const SizedBox(height: 6),
                            Text(_timeLabel(n.createdAt),
                                style: text.labelSmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
