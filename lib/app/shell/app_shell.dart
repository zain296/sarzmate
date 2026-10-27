import 'package:flutter/material.dart';
import '../responsive/size_class.dart';
import '../theme/theme_controller.dart';
import 'app_top_bar.dart';
import '../../features/home/home_screen.dart';


class _TabInfo {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _TabInfo(this.label, this.icon, this.selectedIcon);
}


const _tabs = [
  _TabInfo('Home', Icons.home_outlined, Icons.home),
  _TabInfo('Puzzles', Icons.extension_outlined, Icons.extension),
  _TabInfo('Clock', Icons.schedule_outlined, Icons.schedule),
  _TabInfo('History', Icons.history, Icons.history),
  _TabInfo('Profile', Icons.person_outline, Icons.person),
];

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  // Lets Flutter move the content between layouts (rotate, resize) without
  // throwing away what is inside it.
  final _contentKey = GlobalKey();

  void _select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    final wide = context.isWide;

    final content = Column(
      key: _contentKey,
      children: [
        const AppTopBar(),
        Expanded(
          child: IndexedStack(
            index: _index,
            children: [
              const HomeScreen(), // tab 0
              for (final tab in _tabs.skip(1))
                _PlaceholderTab(title: tab.label),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: wide
            ? Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                for (final tab in _tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: Text(tab.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: outline),
            Expanded(child: content),
          ],
        )
            : content,
      ),
      // On wide screens the rail replaces the bottom bar.
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: outline)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            for (final tab in _tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      ),
    );
  }
}

/// Temporary stand-in until each real screen is built.
class _PlaceholderTab extends StatelessWidget {
  final String title;
  const _PlaceholderTab({required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          SizedBox(
            width: 280,
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.mode,
              builder: (context, mode, _) => SwitchListTile(
                title: const Text('Dark mode (temporary)'),
                value: mode == ThemeMode.dark,
                onChanged: ThemeController.setDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}