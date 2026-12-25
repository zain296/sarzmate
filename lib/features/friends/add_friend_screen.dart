import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final query = _search.text.trim().toLowerCase();
    final results = FriendsStore.directory
        .where((f) => f.name.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Add friends')),
      body: ContentWidth(
        maxWidth: 560,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: AuthField(
                controller: _search,
                hint: 'Search by username',
                suffix: const Icon(Icons.search, size: 18),
                onChanged: (_) => setState(() {}), // re-filter on every key
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text('No players found', style: text.bodyMedium))
              // Rebuilds when a friend is added, to flip Add -> Added.
                  : ValueListenableBuilder<List<Friend>>(
                valueListenable: FriendsStore.friends,
                builder: (context, _, _) => ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final f = results[i];
                    final added = FriendsStore.has(f.name);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            InitialsBadge(f.name, size: 38),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(f.name, style: text.titleMedium),
                                  Text(fmtRating(f.rating),
                                      style: text.bodySmall),
                                ],
                              ),
                            ),
                            added
                                ? Row(children: [
                              Icon(Icons.check,
                                  size: 16, color: scheme.primary),
                              const SizedBox(width: 4),
                              Text('Added', style: text.labelMedium),
                            ])
                                : OutlinedButton(
                              onPressed: () => FriendsStore.add(f),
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
    );
  }
}