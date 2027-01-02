import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/friends/add_friend_screen.dart';
import 'package:sarzmate/features/friends/friend_profile_screen.dart';
import 'package:sarzmate/features/play/online_setup_screen.dart';

class FriendsSection extends StatelessWidget {
  const FriendsSection({super.key});

  void _openAdd(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AddFriendScreen()));
  }

  void _challenge(BuildContext context, Friend f) {
    if (!AppConnection.online.value) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Challenging friends needs internet.')));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OnlineSetupScreen(friend: f)),
    );
  }

  Future<void> _respond(
    BuildContext context,
    FriendRequest req, {
    required bool accept,
  }) async {
    final ok = await FriendsStore.respondToRequest(req, accept: accept);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (accept
                  ? 'Accepted friend request from @${req.senderName}'
                  : 'Declined friend request from @${req.senderName}')
              : 'Could not update friend request. Try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Friends', style: text.titleLarge)),
            TextButton.icon(
              onPressed: () => _openAdd(context),
              icon: const Icon(Icons.person_add_alt, size: 18),
              label: const Text('Add friend'),
            ),
          ],
        ),
        ValueListenableBuilder<List<FriendRequest>>(
          valueListenable: FriendsStore.incomingRequests,
          builder: (context, requests, _) {
            if (requests.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: EdgeInsets.zero,
                borderColor: scheme.primary,
                borderWidth: 1.3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                      child: Text(
                        'FRIEND REQUESTS (${requests.length})',
                        style: text.labelSmall?.copyWith(color: scheme.primary),
                      ),
                    ),
                    for (var i = 0; i < requests.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: scheme.outline),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            InitialsBadge(
                              requests[i].senderName,
                              avatarUrl: requests[i].senderAvatarUrl,
                              size: 38,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('@${requests[i].senderName}',
                                      style: text.titleMedium),
                                  Text(
                                    'Rating ${fmtRating(requests[i].senderRating)}',
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () => _respond(
                                context,
                                requests[i],
                                accept: false,
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                              ),
                              child: const Text('Decline'),
                            ),
                            const SizedBox(width: 6),
                            FilledButton(
                              onPressed: () => _respond(
                                context,
                                requests[i],
                                accept: true,
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                              ),
                              child: const Text('Accept'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        AppCard(
          onTap: () => _openAdd(context),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.search, size: 18, color: text.bodySmall?.color),
              const SizedBox(width: 10),
              Text('Search players to add', style: text.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder<List<Friend>>(
          valueListenable: FriendsStore.friends,
          builder: (context, list, _) {
            if (list.isEmpty) {
              return AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    'No friends added yet. Search by username above to add players.',
                    style: text.bodySmall,
                  ),
                ),
              );
            }
            return AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outline),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              FriendProfileScreen(friend: list[i]),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InitialsBadge(
                                  list[i].name,
                                  avatarUrl: list[i].avatarUrl,
                                  size: 38,
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: list[i].online
                                          ? AppColors.success
                                          : Colors.grey,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: scheme.surface, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('@${list[i].name}',
                                      style: text.titleMedium),
                                  Text(
                                    'Rating ${fmtRating(list[i].rating)}',
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () => _challenge(context, list[i]),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              child: Text('Challenge', style: text.labelMedium),
                            ),
                            IconButton(
                              tooltip: 'Remove friend',
                              icon: Icon(Icons.close,
                                  size: 18, color: text.bodySmall?.color),
                              onPressed: () => FriendsStore.remove(list[i].name),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
