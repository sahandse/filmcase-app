import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../features/auth/auth_screen.dart';
import '../../features/browse/browse_screen.dart';
import '../../features/detail/detail_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/imdb_hub/imdb_hub_screen.dart';
import '../../features/player/player_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/sync/sync_screen.dart';
import '../../features/watchlist/watchlist_screen.dart';
import '../api/api_constants.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', name: NavRoutes.splash, builder: (_, __) => const SplashScreen()),
    ShellRoute(
      builder: (context, state, child) => _MainNavigation(location: state.uri.path, child: child),
      routes: [
    GoRoute(path: '/home', name: NavRoutes.home, builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/movies', name: NavRoutes.movies, builder: (_, __) => const BrowseScreen(type: 'movie')),
    GoRoute(path: '/series', name: NavRoutes.series, builder: (_, __) => const BrowseScreen(type: 'series')),
    GoRoute(path: '/search', name: NavRoutes.search, builder: (_, state) => SearchScreen(key: ValueKey(state.uri.queryParameters['q']), initialQuery: state.uri.queryParameters['q'])),
    GoRoute(path: '/downloads', name: NavRoutes.downloads, builder: (_, __) => const DownloadsScreen()),
      ],
    ),
    GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
    GoRoute(path: '/watchlist', name: NavRoutes.watchlist, builder: (_, __) => const WatchlistScreen()),
    GoRoute(path: '/profile', name: NavRoutes.profile, builder: (_, __) => const ProfileScreen()),
    GoRoute(path: '/settings', name: NavRoutes.settings, builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/imdb', name: NavRoutes.imdbHub, builder: (_, __) => const ImdbHubScreen()),
    GoRoute(path: '/sync', name: NavRoutes.sync, builder: (_, __) => const SyncScreen()),
    GoRoute(path: '/auth', name: 'auth', builder: (_, __) => const AuthScreen()),
    GoRoute(
      path: '/detail/:slug',
      name: NavRoutes.detail,
      builder: (_, state) => DetailScreen(slug: state.pathParameters['slug']),
    ),
    GoRoute(
      path: '/player',
      name: NavRoutes.player,
      builder: (_, state) => PlayerScreen(url: state.uri.queryParameters['url'], title: state.uri.queryParameters['title'], slug: state.uri.queryParameters['slug'], mediaKey: state.uri.queryParameters['mediaKey'], poster: state.uri.queryParameters['poster'], sources: state.extra is List<Map<String, dynamic>> ? state.extra as List<Map<String, dynamic>> : const []),
    ),
  ],
);

class _MainNavigation extends StatelessWidget {
  const _MainNavigation({required this.location, required this.child});
  final String location;
  final Widget child;
  static const paths = ['/home', '/movies', '/series', '/search', '/downloads'];
  @override
  Widget build(BuildContext context) {
    final index = paths.indexOf(location);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) => context.go(paths[i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.movie_outlined), label: 'فیلم‌ها'),
          NavigationDestination(icon: Icon(Icons.tv_outlined), label: 'سریال‌ها'),
          NavigationDestination(icon: Icon(Icons.search), label: 'جستجو'),
          NavigationDestination(icon: Icon(Icons.download_outlined), label: 'دانلودها'),
        ],
      ),
    );
  }
}
