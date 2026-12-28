import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/play/online_setup_screen.dart';

/// Displays a registered player's full profile, ratings, stats, and actions.
class FriendProfileScreen extends StatefulWidget {
  const FriendProfileScreen({super.key, required this.friend});
  final Friend friend;

  @override
  State<FriendProfileScreen> createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  AppUser? _profile;
  bool _loading = true;
  bool _sendingRequest = false;
  bool _requestSent = false;

  Friend get f => widget.friend;

  @override
  void initState() {
    super.initState();
    _loadFullProfile();
  }

  Future<void> _loadFullProfile() async {
    if (!AppConfig.isConfigured || f.id.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', f.id)
          .single();
      if (!mounted) return;
      setState(() {
        _profile = AppUser.fromProfile(row, email: '');
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendRequest() async {
    if (_sendingRequest || f.id.isEmpty) return;
    setState(() => _sendingRequest = true);
    try {
      await FriendsStore.sendFriendRequest(f);
      if (!mounted) return;
      setState(() {
        _sendingRequest = false;
        _requestSent = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Friend request sent to @${f.name}')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _sendingRequest = false);
      FriendsStore.add(f);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added @${f.name} to your friends list')),
      );
    }
  }

  void _challenge() {
    if (!AppConnection.online.value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challenging friends needs internet.')),
      );
      return;
    }
    NotificationsStore.push(
      title: 'Challenge sent',
      body: 'Invited @${f.name} to a match.',
      kind: NotificationKind.friend,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OnlineSetupScreen(friend: f)),
    );
  }

  String _tier(int rating) {
    if (rating >= 2000) return 'Master';
    if (rating >= 1600) return 'Advanced';
    if (rating >= 1200) return 'Intermediate';
    if (rating >= 900) return 'Casual';
    return 'Beginner';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = _profile;
    final displayName = (p != null && p.fullName.trim().isNotEmpty)
        ? p.displayName
        : f.name;
    final rapid = p?.rapidRating ?? f.rating;
    final blitz = p?.blitzRating ?? 1200;
    final bullet = p?.bulletRating ?? 1200;
    final puzzles = p?.puzzleRating ?? 1200;
    final best = p?.bestRapidRating ?? rapid;
    final games = p?.gamesPlayed ?? 0;
    final wins = p?.wins ?? 0;
    final losses = p?.losses ?? 0;
    final draws = p?.draws ?? 0;
    final winRate = p?.winRate ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text('@${f.name}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: ContentWidth(
          maxWidth: 520,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.gamePanel,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    InitialsBadge(
                      displayName,
                      avatarUrl: p?.avatarUrl.isNotEmpty == true
                          ? p!.avatarUrl
                          : f.avatarUrl,
                      size: 80,
                      background: AppColors.gameCard,
                      foreground: Colors.white,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      displayName,
                      style: text.headlineMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@${f.name}',
                      style: text.bodySmall?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.gameCard,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _tier(rapid),
                            style: text.labelMedium
                                ?.copyWith(color: AppColors.darkPrimary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.gameCard,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Best ${fmtRating(best)}',
                            style:
                                text.labelMedium?.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Action buttons
              ValueListenableBuilder<List<Friend>>(
                valueListenable: FriendsStore.friends,
                builder: (context, _, _) {
                  final added = FriendsStore.has(f.name);
                  return Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Challenge',
                          icon: Icons.sports_esports_outlined,
                          onPressed: _challenge,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: added
                            ? OutlinedButton.icon(
                                onPressed: () => FriendsStore.remove(f.name),
                                icon: const Icon(Icons.person_remove_outlined),
                                label: const Text('Remove'),
                              )
                            : OutlinedButton.icon(
                                onPressed:
                                    (_sendingRequest || _requestSent)
                                        ? null
                                        : _sendRequest,
                                icon: Icon(_requestSent
                                    ? Icons.check
                                    : Icons.person_add_alt),
                                label: Text(_requestSent
                                    ? 'Requested'
                                    : (_sendingRequest ? 'Sending…' : 'Add')),
                              ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                Text('RATINGS', style: text.labelSmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _ratingBox(context, 'Rapid', rapid, Icons.timer_outlined),
                    const SizedBox(width: 8),
                    _ratingBox(context, 'Blitz', blitz, Icons.bolt_outlined),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _ratingBox(context, 'Bullet', bullet, Icons.flash_on_outlined),
                    const SizedBox(width: 8),
                    _ratingBox(
                        context, 'Puzzles', puzzles, Icons.extension_outlined),
                  ],
                ),
                const SizedBox(height: 20),
                Text('MATCH RECORD', style: text.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      StatBlock('$games', 'Games'),
                      StatBlock('$wins', 'Wins'),
                      StatBlock('$losses', 'Losses'),
                      StatBlock('$draws', 'Draws'),
                      StatBlock('$winRate%', 'Win rate'),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _ratingBox(
      BuildContext context, String label, int rating, IconData icon) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconBox(icon, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodySmall),
                  Text(fmtRating(rating), style: text.titleLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
