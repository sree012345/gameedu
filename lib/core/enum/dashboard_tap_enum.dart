import 'package:flutter/material.dart';
import 'package:game_edu/core/routes/router_path.dart';

enum DashboardTab {
  home(RouterPath.home, 'Home', 'Game Edu', Icons.home_rounded),
  classes(RouterPath.classes, 'Classes', 'Classes', Icons.menu_book_outlined),
  events(RouterPath.events, 'Events', 'Events', Icons.calendar_today_outlined),
  community(RouterPath.community, 'Community', 'Community', Icons.groups_outlined),
  profile(RouterPath.myProfile, 'Profile', 'Profile', Icons.person_outline_rounded);

  const DashboardTab(this.route, this.label, this.title, this.icon);

  final String route;
  final String label;
  final String title;
  final IconData icon;

  // Existing callers may use DashboardTab.courses for the Classes tab.
  static const courses = classes;

  static DashboardTab? fromRoute(String? name) {
    if (name == RouterPath.courses) return classes;
    for (final tab in values) {
      if (tab.route == name) return tab;
    }
    return null;
  }
}