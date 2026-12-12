import 'package:flutter/material.dart';
import '../core/app_state.dart';
import 'calendar/calendar_screen.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'projects/projects_screen.dart';
import 'settings/settings_screen.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: app.tab, children: const [
          HomeScreen(),
          ProjectsScreen(),
          CalendarScreen(),
          LibraryScreen(),
          SettingsScreen(),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: app.tab,
        onDestinationSelected: app.goTab,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: context.t('nav_home')),
          NavigationDestination(icon: const Icon(Icons.movie_creation_outlined), selectedIcon: const Icon(Icons.movie_creation), label: context.t('nav_projects')),
          NavigationDestination(icon: const Icon(Icons.calendar_month_outlined), selectedIcon: const Icon(Icons.calendar_month), label: context.t('nav_calendar')),
          NavigationDestination(icon: const Icon(Icons.folder_open_outlined), selectedIcon: const Icon(Icons.folder), label: context.t('nav_library')),
          NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: context.t('nav_settings')),
        ],
      ),
    );
  }
}
