import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'fresh_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class TvShellScreen extends StatefulWidget {
  const TvShellScreen({super.key});

  @override
  State<TvShellScreen> createState() => _TvShellScreenState();
}

class _TvShellScreenState extends State<TvShellScreen> {
  int _currentIndex = 0;
  bool _railExtended = false;
  final Set<int> _visited = {0};

  static const _labels = [
    'خانه',
    'جستجو',
    'تازه‌ها',
    'کتابخانه',
    'پروفایل',
  ];

  static const _icons = [
    Icons.home_rounded,
    Icons.search_rounded,
    Icons.new_releases_rounded,
    Icons.bookmarks_rounded,
    Icons.person_rounded,
  ];

  late final List<Widget> _screens = const [
    HomeScreen(),
    SearchScreen(),
    FreshScreen(),
    LibraryScreen(),
    ProfileScreen(),
  ];

  void _select(int index) {
    setState(() {
      _currentIndex = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = IndexedStack(
      index: _currentIndex,
      children: List.generate(
        _screens.length,
        (index) => _visited.contains(index)
            ? TickerMode(enabled: index == _currentIndex, child: _screens[index])
            : const SizedBox.shrink(),
      ),
    );

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) _select(0);
      },
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
        },
        child: FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  Focus(
                    onFocusChange: (hasFocus) {
                      if (_railExtended != hasFocus) {
                        setState(() => _railExtended = hasFocus);
                      }
                    },
                    child: NavigationRail(
                      extended: _railExtended,
                      backgroundColor: scheme.surface,
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _select,
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Icon(
                          Icons.tv_rounded,
                          color: scheme.primary,
                          size: 34,
                        ),
                      ),
                      destinations: List.generate(
                        _labels.length,
                        (index) => NavigationRailDestination(
                          icon: Icon(_icons[index]),
                          label: Text(_labels[index]),
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
