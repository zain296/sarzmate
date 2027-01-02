import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_config.dart';
import 'package:sarzmate/core/connectivity_service.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/friends/friend_profile_screen.dart';

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Friend> _results = const [];
  final Set<String> _sentIds = {};
  bool _loading = false;

  Future<void> _sendRequest(Friend f) async {
    try {
      final status = await FriendsStore.sendFriendRequest(f);
      if (!mounted) return;
      setState(() => _sentIds.add(f.id.isNotEmpty ? f.id : f.name));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'accepted'
                ? 'You and @${f.name} are now friends!'
                : 'Friend request sent to @${f.name}.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send friend request.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    if (!AppConfig.isConfigured || !AppConnection.online.value) {
      if (mounted) {
        setState(() {
          _results = const [];
          _loading = false;
        });
      }
      return;
    }

    if (mounted) setState(() => _loading = true);
    final found = await FriendsStore.searchPlayers(query);
    if (!mounted) return;
    setState(() {
      _results = found;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add friends')),
      body: ValueListenableBuilder<bool>(
        valueListenable: AppConnection.online,
        builder: (context, online, _) => ContentWidth(
          maxWidth: 560,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: AuthField(
                  controller: _search,
                  hint: 'Search by username',
                  suffix: const Icon(Icons.search, size: 18),
                  onChanged: _onQueryChanged,
                ),
              ),
              Expanded(
                child: !online
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Connect to the internet to search SarzMate players.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium,
                          ),
                        ),
                      )
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _results.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    _search.text.trim().isEmpty
                                        ? 'No other players found yet.'
                                        : 'No players match "${_search.text.trim()}".',
                                    textAlign: TextAlign.center,
                                    style: text.bodyMedium,
                                  ),
                                ),
                              )
                            : ValueListenableBuilder<List<Friend>>(
                                valueListenable: FriendsStore.friends,
                                builder: (context, _, _) => ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  itemCount: _results.length,
                                  itemBuilder: (context, i) {
                                    final f = _results[i];
                                    final added = FriendsStore.has(f.name);
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: AppCard(
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                FriendProfileScreen(friend: f),
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          children: [
                                            InitialsBadge(
                                              f.name,
                                              avatarUrl: f.avatarUrl,
                                              size: 38,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text('@${f.name}',
                                                      style: text.titleMedium),
                                                  Text(
                                                    'Rating ${fmtRating(f.rating)}',
                                                    style: text.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            added
                                                ? Row(children: [
                                                    Icon(Icons.check,
                                                        size: 16,
                                                        color: scheme.primary),
                                                    const SizedBox(width: 4),
                                                    Text('Added',
                                                        style: text.labelMedium),
                                                  ])
                                                : _sentIds.contains(f.id.isNotEmpty ? f.id : f.name)
                                                    ? Text('Requested',
                                                        style: text.labelMedium)
                                                    : OutlinedButton(
                                                        onPressed: () =>
                                                            _sendRequest(f),
                                                        child: const Text('Add'),
                                                      ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
