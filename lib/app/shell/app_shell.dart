import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sarzmate/app/responsive/size_class.dart';
import 'package:sarzmate/app/shell/app_top_bar.dart';
import 'package:sarzmate/core/realtime_inbox_service.dart';
import 'package:sarzmate/features/clock/clock_mode.dart';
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

const _clockTab = 2;

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    RealtimeInboxService.start();
  }

  @override
  void dispose() {
    RealtimeInboxService.stop();
    super.dispose();
  }

  // Lets Flutter move the content between phone and wide layouts
  // (rotate, resize) without throwing away what is inside it.
  final _contentKey = GlobalKey();

  void _select(int i) => setState(() => _index = i);

  /// The Android Back button (or back gesture) on the main screen.
  /// 1. Clock running full screen -> the clock decides (it may ask first).
  /// 2. Any other tab            -> go to the Home tab.
  /// 3. Home tab                 -> ask before closing the app.
  Future<void> _onBack() async {
    if (ClockMode.fullscreen.value && _index == _clockTab) {
      await ClockMode.requestBack();
      return;
    }
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    final exit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exit SarzMate?'),
        content: const Text('Do you want to close the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (exit == true) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    final wide = context.isWide;

    // canPop is always false: Back is handled by _onBack above.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: ClockMode.fullscreen,
        builder: (context, clockFullscreen, _) {
          // While the clock runs, only the clock is on screen.
          final immersive = clockFullscreen && _index == _clockTab;

          // The slots below keep their position (a SizedBox takes the place
          // of a hidden bar), so the tabs never lose their state.
          final content = Column(
            key: _contentKey,
            children: [
              immersive ? const SizedBox.shrink() : const AppTopBar(),
              Expanded(
                // IndexedStack keeps every tab alive, so a running chess clock
                // keeps running while you look at another tab.
                child: IndexedStack(
                  index: _index,
                  children: [
                    const HomeScreen(),
                    const PuzzlesScreen(),
                    ClockTab(active: _index == _clockTab),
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
                  immersive
                      ? const SizedBox.shrink()
                      : NavigationRail(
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
                  immersive
                      ? const SizedBox.shrink()
                      : VerticalDivider(width: 1, color: outline),
                  Expanded(child: content),
                ],
              )
                  : content,
            ),
            bottomNavigationBar: (wide || immersive)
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
        },
      ),
    );
  }
}