import 'package:flutter/material.dart';
import 'package:sarzmate/app/responsive/size_class.dart';
import 'package:sarzmate/app/shell/app_top_bar.dart';
import 'package:sarzmate/features/clock/clock_tab.dart';
import 'package:sarzmate/features/history/history_screen.dart';
import 'package:sarzmate/features/home/home_screen.dart';
import 'package:sarzmate/features/profile/profile_screen.dart';
import 'package:sarzmate/features/puzzles/puzzles_screen.dart';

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

  // Lets Flutter move the content between phone and wide layouts
  // (rotate, resize) without throwing away what is inside it.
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
          // IndexedStack keeps every tab alive, so a running chess clock
          // keeps running while you look at another tab.
          child: IndexedStack(
            index: _index,
            children: [
              const HomeScreen(),
              const PuzzlesScreen(),
              ClockTab(active: _index == 2), // 2 = the Clock tab
              const HistoryScreen(),
              const ProfileScreen(),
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