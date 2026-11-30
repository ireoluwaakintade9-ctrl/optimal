import 'package:flutter/material.dart';

import '../widgets/optimal_logo.dart';
import '../widgets/optimal_navigation_symbols.dart';
import 'ai_session_screen.dart';
import 'classes_screen.dart';
import 'notifications_screen.dart';
import 'research_screen.dart';
import 'settings_screen.dart';

class RootShell extends StatefulWidget {
  final String role;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  const RootShell({
    super.key,
    required this.role,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      AiSessionScreen(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      ClassesScreen(role: widget.role),
      const ResearchScreen(),
    ];

    return Scaffold(
      appBar: _index == 0
          ? null
          : AppBar(
              centerTitle: false,
              titleSpacing: 16,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const OptimalWordmark(),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      widget.role.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .5,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                // Notifications
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Notifications',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(role: widget.role),
                    ),
                  ),
                ),

                // Settings
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(
                          themeMode: widget.themeMode,
                          onThemeModeChanged: widget.onThemeModeChanged,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(width: 8),
              ],
            ),

      body: IndexedStack(index: _index, children: screens),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          setState(() {
            _index = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.lyra,
              selected: false,
            ),
            selectedIcon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.lyra,
              selected: true,
            ),
            label: 'Lyra',
          ),
          NavigationDestination(
            icon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.classes,
              selected: false,
            ),
            selectedIcon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.classes,
              selected: true,
            ),
            label: 'Classes',
          ),
          NavigationDestination(
            icon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.research,
              selected: false,
            ),
            selectedIcon: OptimalNavigationIcon(
              symbol: OptimalNavigationSymbol.research,
              selected: true,
            ),
            label: 'Research',
          ),
        ],
      ),
    );
  }
}
