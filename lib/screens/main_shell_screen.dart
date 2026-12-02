import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'fresh_screen.dart';
import 'search_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';

class MainShellScreen extends StatefulWidget {
  final List<Widget>? screens;
  const MainShellScreen({super.key, this.screens});
  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}
class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  final Set<int> _visited = {0};
  void _select(int index) => setState(() { _currentIndex = index; _visited.add(index); });
  static const _labels = ['خانه', 'کاوش', 'تازه‌ها', 'کتابخانه', 'پروفایل'];
  static const _icons = [Icons.home_outlined, Icons.explore_outlined,
    Icons.new_releases_outlined, Icons.bookmarks_outlined, Icons.person_outline_rounded];
  late final List<Widget> _screens = widget.screens ?? [
    const HomeScreen(), const SearchScreen(), const FreshScreen(), const LibraryScreen(), const ProfileScreen(),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final wide = size.maxWidth >= 900;
    final content = IndexedStack(index: _currentIndex, children: List.generate(_screens.length, (index) =>
      _visited.contains(index) ? TickerMode(enabled: index == _currentIndex, child: _screens[index]) : const SizedBox.shrink()));
    return PopScope(canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) { if (!didPop && _currentIndex != 0) _select(0); },
      child: Scaffold(
      body: wide ? Row(children: [
        NavigationRail(
          extended: size.maxWidth >= 1200,
          backgroundColor: Theme.of(context).colorScheme.surface,
          selectedIndex: _currentIndex,
          onDestinationSelected: _select,
          leading: Padding(padding: const EdgeInsets.symmetric(vertical: 24),
            child: Tooltip(message: 'Filmcase', child: Icon(Icons.theaters_rounded,
              color: Theme.of(context).colorScheme.primary, size: 36))),
          destinations: List.generate(_labels.length, (index) =>
            NavigationRailDestination(icon: Icon(_icons[index]), label: Text(_labels[index]))),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: content),
      ]) : content,
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _select,
        destinations: List.generate(_labels.length, (index) => NavigationDestination(
          icon: Icon(_icons[index]), label: _labels[index])),
      ),
    ));
  });
}
