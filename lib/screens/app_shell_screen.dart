import 'package:flutter/material.dart';

import '../utils/app_theme.dart';
import 'analytics_screen.dart';
import 'daily_log_screen.dart';
import 'home_screen.dart';
import 'logging_screen.dart';
import 'settings_screen.dart';

class AppShellScreen extends StatefulWidget {
  const AppShellScreen({super.key});

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  int _currentIndex = 0;

  static const List<
    ({IconData icon, IconData activeIcon, String label})
  > _navItems = <({IconData icon, IconData activeIcon, String label})>[
    (
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    (
      icon: Icons.add_circle_outline,
      activeIcon: Icons.add_circle_rounded,
      label: 'Log Food',
    ),
    (
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Insights',
    ),
    (
      icon: Icons.list_alt_outlined,
      activeIcon: Icons.list_alt_rounded,
      label: 'Daily Log',
    ),
    (
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    LoggingScreen(),
    AnalyticsScreen(),
    DailyLogScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1000) {
          return _WideShell(
            currentIndex: _currentIndex,
            onTabSelected: (i) => setState(() => _currentIndex = i),
            navItems: _navItems,
            pages: _pages,
          );
        }
        return _NarrowShell(
          currentIndex: _currentIndex,
          onTabSelected: (i) => setState(() => _currentIndex = i),
          navItems: _navItems,
          pages: _pages,
        );
      },
    );
  }
}

// ── Wide layout: persistent sidebar ──────────────────────────────────────────

class _WideShell extends StatelessWidget {
  const _WideShell({
    required this.currentIndex,
    required this.onTabSelected,
    required this.navItems,
    required this.pages,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final List<({IconData icon, IconData activeIcon, String label})> navItems;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: <Widget>[
          _Sidebar(
            currentIndex: currentIndex,
            onTabSelected: onTabSelected,
            navItems: navItems,
          ),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(
            child: IndexedStack(index: currentIndex, children: pages),
          ),
        ],
      ),
    );
  }
}

// ── Sidebar ───────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.currentIndex,
    required this.onTabSelected,
    required this.navItems,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final List<({IconData icon, IconData activeIcon, String label})> navItems;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: Theme.of(context).cardTheme.color,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Wordmark
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.sagePrimary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'NutriScan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(height: 1),
            ),
            const SizedBox(height: 12),
            // Nav items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                itemCount: navItems.length,
                itemBuilder: (context, i) {
                  final item = navItems[i];
                  return _SidebarNavItem(
                    icon: item.icon,
                    activeIcon: item.activeIcon,
                    label: item.label,
                    isSelected: currentIndex == i,
                    onTap: () => onTabSelected(i),
                  );
                },
              ),
            ),
            // Footer
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(height: 1),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Text(
                'NutriScan v1.0',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppTheme.textMuted,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? AppTheme.mintLight
                : _hovered
                ? AppTheme.bgPage
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                widget.isSelected ? widget.activeIcon : widget.icon,
                color: widget.isSelected
                    ? AppTheme.sagePrimary
                    : AppTheme.textMuted,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                widget.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: widget.isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: widget.isSelected
                          ? AppTheme.sagePrimary
                          : AppTheme.textDark,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Narrow layout: bottom nav bar ─────────────────────────────────────────────

class _NarrowShell extends StatelessWidget {
  const _NarrowShell({
    required this.currentIndex,
    required this.onTabSelected,
    required this.navItems,
    required this.pages,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final List<({IconData icon, IconData activeIcon, String label})> navItems;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: IndexedStack(
          key: ValueKey<int>(currentIndex),
          index: currentIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTabSelected,
        destinations: navItems
            .map(
              (item) => NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.activeIcon),
                label: item.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

