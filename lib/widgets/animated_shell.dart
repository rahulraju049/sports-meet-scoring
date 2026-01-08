import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

// Placeholder for screens to avoid errors before they are refactored
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/setup/house_screen.dart';
import '../screens/setup/event_screen.dart';
import '../screens/entry/result_screen.dart';
import '../screens/reports/leaderboard_screen.dart';
import '../screens/admin/admin_user_screen.dart';

class AnimatedShell extends StatefulWidget {
  const AnimatedShell({super.key});

  @override
  State<AnimatedShell> createState() => _AnimatedShellState();
}

class _AnimatedShellState extends State<AnimatedShell> {
  int _selectedIndex = 0;
  
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    final List<Widget> pages = [
      const DashboardScreen(),
      const HouseScreen(),
      const EventScreen(),
      const ResultScreen(),
      const LeaderboardScreen(),
      if (appState.isAdmin) const AdminUserScreen(),
    ];

    final List<NavigationRailDestination> desktopDestinations = [
      NavigationRailDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: Text('Dashboard', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
      NavigationRailDestination(icon: const Icon(Icons.house_outlined), selectedIcon: const Icon(Icons.house), label: Text('Houses', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
      NavigationRailDestination(icon: const Icon(Icons.sports_outlined), selectedIcon: const Icon(Icons.sports), label: Text('Events', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
      NavigationRailDestination(icon: const Icon(Icons.edit_note_outlined), selectedIcon: const Icon(Icons.edit_note), label: Text('Entry', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
      NavigationRailDestination(icon: const Icon(Icons.leaderboard_outlined), selectedIcon: const Icon(Icons.leaderboard), label: Text('Leaderboard', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
      if (appState.isAdmin) NavigationRailDestination(icon: const Icon(Icons.admin_panel_settings_outlined), selectedIcon: const Icon(Icons.admin_panel_settings), label: Text('Admin', style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.bold))),
    ];

    final List<NavigationDestination> mobileDestinations = [
      const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
      const NavigationDestination(icon: Icon(Icons.house_outlined), selectedIcon: Icon(Icons.house), label: 'Houses'),
      const NavigationDestination(icon: Icon(Icons.sports_outlined), selectedIcon: Icon(Icons.sports), label: 'Events'),
      const NavigationDestination(icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Entry'),
      const NavigationDestination(icon: Icon(Icons.leaderboard_outlined), selectedIcon: Icon(Icons.leaderboard), label: 'Leaderboard'),
      if (appState.isAdmin) const NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), selectedIcon: Icon(Icons.admin_panel_settings), label: 'Admin'),
    ];

    // Responsive layout: Rail on widely screens, Bar on small screens (though likely Desktop focused)
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: isDesktop ? null : AppBar(
        title: Text('Athletic Fiesta 2026', style: AppTheme.titleMedium),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AppState>().logout(),
          ),
        ],
      ),
      body: Row(
        children: [
          if (isDesktop)
            FadeInLeft(
              duration: const Duration(milliseconds: 600),
              child: NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (int index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                labelType: NavigationRailLabelType.all,
                backgroundColor: Theme.of(context).colorScheme.surface,
                destinations: desktopDestinations,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24.0),
                  child: Icon(Icons.sports_score, size: 48, color: Theme.of(context).colorScheme.primary),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 24.0),
                      child: IconButton(
                        icon: const Icon(Icons.logout),
                        onPressed: () => context.read<AppState>().logout(),
                        tooltip: 'Logout',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (isDesktop) const VerticalDivider(thickness: 1, width: 1),
          
          Expanded(
            child: FadeInRight(
              key: ValueKey(_selectedIndex),
              duration: const Duration(milliseconds: 400),
              child: Container(
                color: Theme.of(context).colorScheme.surface,
                child: pages[_selectedIndex], // This will be the active screen
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop ? null : NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: mobileDestinations,
      ),
    );
  }
}
