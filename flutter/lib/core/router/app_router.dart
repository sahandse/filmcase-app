import '../ui/cinema_transition.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/auth/auth_page.dart';
import '../../features/device_link/presentation/pages/device_link/device_link_page.dart';
import '../../features/support/presentation/pages/support/support_page.dart';
import '../../features/support/presentation/pages/title_request/title_request_page.dart';
import '../../features/actors/presentation/pages/actors/actors_page.dart';
import '../../features/actors/presentation/pages/actor_titles/actor_titles_page.dart';
import '../../features/reels/presentation/pages/reels/reels_page.dart';
import '../../features/tv/tv_catalog.dart';
import '../../features/tv/presentation/pages/tv_catalog/tv_catalog_page.dart';
import '../../features/tv/tv_discover.dart';
import '../../features/tv/tv_auth_screen.dart';
import '../../features/family/presentation/pages/family/family_page.dart';
import '../family/family_mode.dart';
import '../../features/browse/presentation/pages/browse/browse_page.dart';
import '../../features/detail/presentation/pages/detail/detail_page.dart';
import '../../features/downloads/presentation/pages/downloads/downloads_page.dart';
import '../../features/home/presentation/pages/home/home_page.dart';
import '../../features/history/presentation/pages/history/history_page.dart';
import '../../features/imdb_hub/presentation/pages/imdb_hub/imdb_hub_page.dart';
import '../../features/calendar/presentation/pages/release_calendar/release_calendar_page.dart';
import '../../features/updates/presentation/pages/content_updates/content_updates_page.dart';
import '../../features/library/presentation/pages/personal_library/personal_library_page.dart';
import '../../features/player/presentation/pages/player/player_page.dart';
import '../../features/profile/presentation/pages/profile/profile_page.dart';
import '../../features/search/presentation/pages/search/search_page.dart';
import '../../features/settings/presentation/pages/settings/settings_page.dart';
import '../../features/splash/presentation/pages/splash/splash_page.dart';
import '../../features/sync/presentation/pages/sync/sync_page.dart';
import '../../features/watchlist/presentation/pages/watchlist/watchlist_page.dart';
import '../api/api_constants.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  refreshListenable: FamilyMode.enabled,
  redirect: (_, state) {
    if (state.uri.scheme == 'filmcase') {
      final p = state.uri.path;
      return p.isEmpty ? '/home' : p;
    }
    if (TvDevice.active && state.uri.path == '/device-link') return '/home';
    if (TvDevice.active && state.uri.path == '/downloads') return '/home';
    if (!FamilyMode.enabled.value) return null;
    final path = state.uri.path;
    if (path == '/player' && !FamilyMode.canPlay(state.uri.queryParameters['url'])) return '/home';
    if (const ['/downloads', '/history', '/watchlist', '/imdb', '/calendar', '/updates', '/library', '/sync', '/auth', '/device-link', '/settings', '/profile'].contains(path)) return '/family';
    return null;
  },
  routes: [
    GoRoute(path: '/splash', name: NavRoutes.splash, builder: (_, __) => const SplashPage()),
    ShellRoute(
      builder: (context, state, child) => TvDevice.active ? TvShell(location: state.uri.path, child: child) : _MainNavigation(location: state.uri.path, child: child),
      routes: [
    GoRoute(path: '/home', name: NavRoutes.home, builder: (_, __) => TvDevice.active ? const TvCatalogPage() : const HomePage()),
    GoRoute(path: '/movies', name: NavRoutes.movies, builder: (_, __) => TvDevice.active ? const TvCatalogPage(key: ValueKey('movie'), type: 'movie') : const BrowsePage(type: 'movie')),
    GoRoute(path: '/series', name: NavRoutes.series, builder: (_, __) => TvDevice.active ? const TvCatalogPage(key: ValueKey('series'), type: 'series') : const BrowsePage(type: 'series')),
    GoRoute(path: '/search', name: NavRoutes.search, builder: (_, state) => TvDevice.active ? TvCatalogPage(key: ValueKey(state.uri.queryParameters['q']), search: true, initialQuery: state.uri.queryParameters['q'] ?? '') : SearchPage(initialQuery: state.uri.queryParameters['q'])),
    GoRoute(path: '/genres', builder: (_, __) => TvDevice.active ? const TvDiscoverScreen(kind: 'genre') : const HomePage()),
    GoRoute(path: '/countries', builder: (_, __) => TvDevice.active ? const TvDiscoverScreen(kind: 'country') : const HomePage()),
    GoRoute(path: '/actors', builder: (_, __) => TvDevice.active ? const TvDiscoverScreen(kind: 'actor') : const HomePage()),
    GoRoute(path: '/downloads', name: NavRoutes.downloads, builder: (_, __) => const DownloadsPage()),
    GoRoute(path: '/watchlist', name: NavRoutes.watchlist, builder: (_, __) => const WatchlistPage()),
    GoRoute(path: '/profile', name: NavRoutes.profile, builder: (_, __) => const ProfilePage()),
    GoRoute(path: '/library', builder: (_, __) => const PersonalLibraryPage()),
    GoRoute(path: '/reels', builder: (_, __) => const ReelsPage()),
    GoRoute(path: '/actors', builder: (_, __) => const ActorsPage()),
    GoRoute(path: '/actors/:name', builder: (_, state) => ActorTitlesPage(actorName: Uri.decodeComponent(state.pathParameters['name'] ?? ''))),
      ],
    ),
    GoRoute(path: '/device-link', builder: (_, __) => const DeviceLinkPage()),
    GoRoute(path: '/support', builder: (_, __) => const SupportPage()),
    GoRoute(path: '/request-title', builder: (_, __) => const TitleRequestPage()),
    GoRoute(path: '/family', builder: (_, __) => const FamilyPage()),
    GoRoute(path: '/history', builder: (_, __) => const HistoryPage()),
    GoRoute(path: '/settings', name: NavRoutes.settings, builder: (_, __) => const SettingsPage()),
    GoRoute(path: '/updates', builder: (_, __) => const ContentUpdatesPage()),
    GoRoute(path: '/calendar', builder: (_, __) => const ReleaseCalendarPage()),
    GoRoute(path: '/imdb', name: NavRoutes.imdbHub, builder: (_, state) => ImdbHubPage(initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0)),
    GoRoute(path: '/sync', name: NavRoutes.sync, builder: (_, __) => const SyncPage()),
    GoRoute(path: '/auth', name: 'auth', builder: (_, __) => TvDevice.active ? const TvAuthScreen() : const AuthPage()),
    GoRoute(
      path: '/detail/:slug',
      name: NavRoutes.detail,
      pageBuilder: (context,state) {
        final child=DetailPage(slug:state.pathParameters['slug'],resumeKey:state.uri.queryParameters['resume'],openPlayback:state.uri.queryParameters['play']=='1');
        if(TvDevice.active||MediaQuery.disableAnimationsOf(context))return NoTransitionPage(key:state.pageKey,child:child);
        return CustomTransitionPage(key:state.pageKey,child:child,transitionDuration:const Duration(milliseconds:200),reverseTransitionDuration:const Duration(milliseconds:150),transitionsBuilder:(context,animation,secondaryAnimation,child)=>CinemaTransition(animation:animation,child:child));
      },
    ),
    GoRoute(
      path: '/player',
      name: NavRoutes.player,
      builder: (_, state) => PlayerPage(url: state.uri.queryParameters['url'], title: state.uri.queryParameters['title'], slug: state.uri.queryParameters['slug'], mediaKey: state.uri.queryParameters['mediaKey'], poster: state.uri.queryParameters['poster'], sources: state.extra is List<Map<String, dynamic>> ? state.extra as List<Map<String, dynamic>> : state.extra is Map && (state.extra as Map)['sources'] is List<Map<String,dynamic>> ? (state.extra as Map)['sources'] as List<Map<String,dynamic>> : const [], nextAvailable: state.extra is Map && (state.extra as Map)['next_available']==true),
    ),
  ],
);

class _MainNavigation extends StatelessWidget {
  const _MainNavigation({required this.location, required this.child});
  final String location;
  final Widget child;
  static const paths = ['/home', '/movies', '/series', '/reels'];
  static const profilePaths = ['/home', '/movies', '/series', '/reels', '/profile'];
  @override
  Widget build(BuildContext context) {
    final kids = FamilyMode.enabled.value;
    final tabs = kids ? paths.take(3).toList() : profilePaths;
    final index = tabs.indexOf(location);
    return PopScope(
      canPop: location == '/home',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && location != '/home') context.go('/home');
      },
      child: Scaffold(
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index < 0 ? 0 : index,
          onDestinationSelected: (i) => context.go(tabs[i]),
          destinations: kids
              ? const [
                  NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
                  NavigationDestination(icon: Icon(Icons.movie_outlined), selectedIcon: Icon(Icons.movie_rounded), label: 'فیلم‌ها'),
                  NavigationDestination(icon: Icon(Icons.tv_outlined), selectedIcon: Icon(Icons.tv_rounded), label: 'سریال‌ها'),
                ]
              : const [
                  NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
                  NavigationDestination(icon: Icon(Icons.movie_outlined), selectedIcon: Icon(Icons.movie_rounded), label: 'فیلم‌ها'),
                  NavigationDestination(icon: Icon(Icons.tv_outlined), selectedIcon: Icon(Icons.tv_rounded), label: 'سریال‌ها'),
                  NavigationDestination(icon: Icon(Icons.slow_motion_video_outlined), selectedIcon: Icon(Icons.slow_motion_video_rounded), label: 'ریلز'),
                  NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'پروفایل'),
                ],
        ),
      ),
    );
  }
}
