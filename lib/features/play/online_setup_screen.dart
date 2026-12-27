import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/friend.dart';
import 'package:sarzmate/features/play/online_search_screen.dart';

const _options = <({String name, String subtitle, int min, IconData icon})>[
  (name: 'Bullet', subtitle: '1 min each · fast & intense', min: 1, icon: Icons.flash_on_outlined),
  (name: 'Blitz', subtitle: '3 min each · quick tactics', min: 3, icon: Icons.bolt_outlined),
  (name: 'Blitz', subtitle: '5 min each · balanced pace', min: 5, icon: Icons.speed_outlined),
  (name: 'Rapid', subtitle: '10 min each · classic online', min: 10, icon: Icons.timer_outlined),
  (name: 'Daily', subtitle: '1 day per move · notified on move', min: 1440, icon: Icons.calendar_today_outlined),
];

/// Choose a time control (including 1-day-per-move Daily chess), then search.
class OnlineSetupScreen extends StatefulWidget {
  const OnlineSetupScreen({super.key, this.friend});
  final Friend? friend;

  @override
  State<OnlineSetupScreen> createState() => _OnlineSetupScreenState();
}

class _OnlineSetupScreenState extends State<OnlineSetupScreen> {
  int _selected = 3; // Rapid 10 min default

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final friend = widget.friend;
    final chosen = _options[_selected];

    return Scaffold(
      appBar: AppBar(
        title: Text(friend == null ? 'Play online' : 'Challenge ${friend.name}'),
      ),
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
                  borderWidth: i == _selected ? 1.6 : 1,
                  child: Row(
                    children: [
                      IconBox(_options[i].icon, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(_options[i].name, style: text.titleMedium),
                                if (_options[i].min == 1440) ...[
                                  const SizedBox(width: 8),
                                  const PillChip('ASYNC'),
                                ],
                              ],
                            ),
                            Text(_options[i].subtitle, style: text.bodySmall),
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
                label: friend == null
                    ? (chosen.min == 1440 ? 'Start daily game' : 'Start game')
                    : 'Send challenge',
                icon: Icons.arrow_forward,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OnlineSearchScreen(
                      minutes: chosen.min,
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
