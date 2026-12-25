import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/play/online_search_screen.dart';

// One time option per card: a record with named fields.
const _options = <({String name, int min})>[
  (name: 'Bullet', min: 1),
  (name: 'Blitz', min: 3),
  (name: 'Blitz', min: 5),
  (name: 'Rapid', min: 10),
];

/// Choose a time control, then search (or challenge a friend).
class OnlineSetupScreen extends StatefulWidget {
  const OnlineSetupScreen({super.key, this.friend});
  final Friend? friend; // set when challenging a friend

  @override
  State<OnlineSetupScreen> createState() => _OnlineSetupScreenState();
}

class _OnlineSetupScreenState extends State<OnlineSetupScreen> {
  int _selected = 2; // 5 min

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final friend = widget.friend;

    return Scaffold(
      appBar: AppBar(
          title: Text(friend == null ? 'Play online' : 'Challenge ${friend.name}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CHOOSE A TIME CONTROL', style: text.labelSmall),
              const SizedBox(height: 10),
              for (var i = 0; i < _options.length; i++) ...[
                AppCard(
                  onTap: () => setState(() => _selected = i),
                  padding: const EdgeInsets.all(14),
                  borderColor: i == _selected ? scheme.primary : null,
                  borderWidth: i == _selected ? 1.5 : 1,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_options[i].name, style: text.titleMedium),
                            Text('${_options[i].min} minutes each',
                                style: text.bodySmall),
                          ],
                        ),
                      ),
                      if (i == _selected)
                        Icon(Icons.check_circle, color: scheme.primary),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 16),
              PrimaryButton(
                label: friend == null ? 'Start game' : 'Send challenge',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OnlineSearchScreen(
                      minutes: _options[_selected].min,
                      friend: friend,
                    ),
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