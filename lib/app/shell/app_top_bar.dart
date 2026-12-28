import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/app/widgets/sarz_logo.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/features/notifications/notifications_screen.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outline)),
      ),
      child: Row(
        children: [
          const SarzLogo(size: 32),
          const SizedBox(width: 12),
          Text.rich(
            TextSpan(
              text: 'Sarz',
              children: [
                TextSpan(
                  text: 'Mate',
                  style: TextStyle(color: scheme.primary),
                ),
              ],
            ),
            style: text.titleLarge,
          ),
          const Spacer(),
          ValueListenableBuilder<List<AppNotification>>(
            valueListenable: NotificationsStore.items,
            builder: (context, items, _) {
              final unread = items.where((n) => !n.read).length;
              return IconButton(
                tooltip: 'Notifications',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none),
                    if (unread > 0)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.lossRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 4),
          // Shows the player's DP (photo / chess avatar) or initials fallback.
          ValueListenableBuilder<AppUser?>(
            valueListenable: CurrentUser.user,
            builder: (context, user, _) => InitialsBadge(
              user?.displayName ?? 'Guest',
              avatarUrl: user?.avatarUrl,
              size: 32,
              round: true,
              background: scheme.primary,
              foreground: scheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
