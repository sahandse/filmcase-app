package com.example.ui

import android.net.Uri
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.LiveTv
import androidx.compose.material.icons.outlined.Movie
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.LiveTv
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.WifiOff
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.TextButton
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.activity.compose.BackHandler
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import android.app.Activity
import android.content.pm.PackageManager
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.example.BuildConfig
import com.example.R
import com.example.core.NavRoutes
import com.example.core.NetworkMonitor
import com.example.core.NewEpisodesWorker
import com.example.data.download.DownloadRepository
import com.example.data.library.UserLibraryRepository
import com.example.data.model.ImdbHubTab
import com.example.data.model.MediaTitle
import com.example.data.model.PlaybackPayload
import com.example.data.model.StreamSource
import com.example.data.repository.FilmCaseRepository
import com.example.data.repository.ImdbRepository
import com.example.features.browse.BrowseScreen
import com.example.features.browse.SeeAllScreen
import com.example.features.debug.DebugScreen
import com.example.features.detail.DetailScreen
import com.example.features.downloads.DownloadsScreen
import com.example.features.home.HomeScreen
import com.example.features.imdb.ImdbCinemaHubScreen
import com.example.features.player.PlayerScreen
import com.example.features.profile.ProfileScreen
import com.example.features.search.SearchScreen
import com.example.features.settings.SettingsScreen
import com.example.features.splash.SplashScreen
import com.example.features.watchlist.WatchlistScreen
import androidx.compose.runtime.CompositionLocalProvider
import com.example.ui.components.LocalTvMode
import com.example.ui.components.ParentalPinDialog
import com.example.ui.viewmodel.BrowseViewModel
import com.example.ui.viewmodel.DebugViewModel
import com.example.ui.viewmodel.DetailViewModel
import com.example.ui.viewmodel.DownloadsViewModel
import com.example.ui.viewmodel.HomeViewModel
import com.example.ui.viewmodel.ImdbHubViewModel
import com.example.ui.viewmodel.SearchViewModel
import com.example.ui.viewmodel.SimpleViewModelFactory
import com.example.ui.viewmodel.SplashViewModel
import kotlinx.coroutines.launch

private data class BottomTab(
    val route: String,
    val labelRes: Int,
    val selectedIcon: ImageVector,
    val unselectedIcon: ImageVector,
    val testTag: String
)

private val TopLevelTabs = listOf(
    BottomTab(
        route = NavRoutes.ROUTE_HOME,
        labelRes = R.string.nav_home,
        selectedIcon = Icons.Rounded.Home,
        unselectedIcon = Icons.Outlined.Home,
        testTag = "nav_tab_home"
    ),
    BottomTab(
        route = NavRoutes.ROUTE_MOVIES,
        labelRes = R.string.nav_movies,
        selectedIcon = Icons.Rounded.Movie,
        unselectedIcon = Icons.Outlined.Movie,
        testTag = "nav_tab_movies"
    ),
    BottomTab(
        route = NavRoutes.ROUTE_SERIES,
        labelRes = R.string.nav_series,
        selectedIcon = Icons.Rounded.LiveTv,
        unselectedIcon = Icons.Outlined.LiveTv,
        testTag = "nav_tab_series"
    ),
    BottomTab(
        route = NavRoutes.ROUTE_SEARCH,
        labelRes = R.string.nav_search,
        selectedIcon = Icons.Rounded.Search,
        unselectedIcon = Icons.Outlined.Search,
        testTag = "nav_tab_search"
    ),
    BottomTab(
        route = NavRoutes.ROUTE_DOWNLOADS,
        labelRes = R.string.nav_downloads,
        selectedIcon = Icons.Rounded.Download,
        unselectedIcon = Icons.Outlined.Download,
        testTag = "nav_tab_downloads"
    )
)

@Composable
fun FilmCaseApp(
    repository: FilmCaseRepository,
    imdbRepository: ImdbRepository,
    downloadRepository: DownloadRepository,
    userLibrary: UserLibraryRepository,
    networkMonitor: NetworkMonitor,
    initialDeepLinkKey: String? = null,
    initialSearchQuery: String? = null,
    onSearchQueryConsumed: () -> Unit = {}
) {
    val navController = rememberNavController()
    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = backStackEntry?.destination?.route
    val scope = rememberCoroutineScope()

    LaunchedEffect(userLibrary) {
        userLibrary.loadAll()
    }

    val continueWatching by userLibrary.continueWatching.collectAsStateWithLifecycle()
    val watchlist by userLibrary.watchlist.collectAsStateWithLifecycle()
    val recentSearches by userLibrary.recentSearches.collectAsStateWithLifecycle()
    val preferences by userLibrary.preferences.collectAsStateWithLifecycle()
    val watchedKeys by userLibrary.watchedKeys.collectAsStateWithLifecycle()
    val watchedTitles by userLibrary.watchedTitles.collectAsStateWithLifecycle()
    val episodeProgress by userLibrary.episodeProgress.collectAsStateWithLifecycle()
    val genreCounts by userLibrary.genreCounts.collectAsStateWithLifecycle()
    val userReviews by userLibrary.userReviews.collectAsStateWithLifecycle()
    val isOnline by networkMonitor.isOnline.collectAsStateWithLifecycle()
    val bookmarkedKeys = remember(watchlist) { watchlist.map { it.detailKey }.toSet() }
    var deepLinkConsumed by remember { mutableStateOf(false) }
    var showKidsExitPinDialog by remember { mutableStateOf(false) }
    var showExitDialog by remember { mutableStateOf(false) }

    val showChrome = currentRoute in setOf(
        NavRoutes.ROUTE_HOME,
        NavRoutes.ROUTE_MOVIES,
        NavRoutes.ROUTE_SERIES,
        NavRoutes.ROUTE_SEARCH,
        NavRoutes.ROUTE_DOWNLOADS
    )
    val showOfflineBanner = !isOnline && showChrome && currentRoute != NavRoutes.ROUTE_DOWNLOADS

    // Keep top-level tab ViewModels alive across tab switches
    val homeViewModel: HomeViewModel = viewModel(
        key = "home_vm",
        factory = remember(repository) { SimpleViewModelFactory { HomeViewModel(repository) } }
    )
    val moviesViewModel: BrowseViewModel = viewModel(
        key = "movies_vm",
        factory = remember(repository) {
            SimpleViewModelFactory { BrowseViewModel(repository, contentType = "movie") }
        }
    )
    val seriesViewModel: BrowseViewModel = viewModel(
        key = "series_vm",
        factory = remember(repository) {
            SimpleViewModelFactory { BrowseViewModel(repository, contentType = "series") }
        }
    )
    val searchViewModel: SearchViewModel = viewModel(
        key = "search_vm",
        factory = remember(repository) { SimpleViewModelFactory { SearchViewModel(repository) } }
    )
    val downloadsViewModel: DownloadsViewModel = viewModel(
        key = "downloads_vm",
        factory = remember(downloadRepository) {
            SimpleViewModelFactory { DownloadsViewModel(downloadRepository) }
        }
    )

    val downloadsState by downloadsViewModel.state.collectAsStateWithLifecycle()

    fun openDetail(title: MediaTitle) {
        repository.cacheTitle(title)
        scope.launch { userLibrary.recordTitleInterest(title) }
        val encodedKey = Uri.encode(title.detailKey)
        navController.navigate("${NavRoutes.ROUTE_DETAIL}/$encodedKey")
    }

    fun handleToggleKidsMode() {
        if (preferences.kidsModeEnabled) {
            showKidsExitPinDialog = true
        } else {
            scope.launch {
                userLibrary.updatePreferences { it.copy(kidsModeEnabled = true) }
            }
        }
    }

    fun selectTab(route: String) {
        if (currentRoute == route) return
        navController.navigate(route) {
            popUpTo(NavRoutes.ROUTE_HOME) { saveState = true }
            launchSingleTop = true
            restoreState = true
        }
    }

    LaunchedEffect(initialSearchQuery) {
        val query = initialSearchQuery
        if (!query.isNullOrBlank()) {
            selectTab(NavRoutes.ROUTE_SEARCH)
            searchViewModel.onQueryChange(query)
            // Hand the request back so the same query can be sent again later.
            onSearchQueryConsumed()
        }
    }

    // The startup link is consumed by the splash flow. A link that arrives later (activity
    // is singleTop) replaces it, so route the new one instead of dropping it.
    var handledDeepLinkKey by remember { mutableStateOf(initialDeepLinkKey) }
    LaunchedEffect(initialDeepLinkKey) {
        val key = initialDeepLinkKey ?: return@LaunchedEffect
        if (key == handledDeepLinkKey) return@LaunchedEffect
        handledDeepLinkKey = key
        openDetail(MediaTitle(id = key, slug = key))
    }

    val tabContentModifier = if (showOfflineBanner) Modifier else Modifier.statusBarsPadding()

    val context = LocalContext.current
    val systemTv = remember { context.packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) }
    // TV mode can be forced on by the user (e.g. for testing 10-foot UI on a phone/tablet).
    // The dedicated TV build flavor is always in TV mode.
    val isTv = BuildConfig.IS_TV_BUILD || preferences.forceTvMode || systemTv
    val firstTabFocusRequester = remember { FocusRequester() }
    LaunchedEffect(isTv) {
        if (isTv) runCatching { firstTabFocusRequester.requestFocus() }
    }

    // On the home screen, intercept Back to confirm app exit instead of leaving silently.
    BackHandler(enabled = currentRoute == NavRoutes.ROUTE_HOME && !showExitDialog) {
        showExitDialog = true
    }

    CompositionLocalProvider(LocalTvMode provides isTv) {
    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        val useRail = maxWidth >= 600.dp || isTv

        Row(modifier = Modifier.fillMaxSize().padding(if (isTv) 32.dp else 0.dp)) {
            if (showChrome && useRail) {
                // Kelaket-style rail: icon-only on TV, selected item gets a filled
                // blue-tinted rounded square, no divider against the page.
                NavigationRail(
                    containerColor = MaterialTheme.colorScheme.background,
                    modifier = Modifier
                        .fillMaxHeight()
                        .width(if (isTv) 96.dp else 80.dp)
                        .statusBarsPadding()
                ) {
                    TopLevelTabs.forEach { tab ->
                        val selected = currentRoute == tab.route
                        NavigationRailItem(
                            selected = selected,
                            onClick = { selectTab(tab.route) },
                            icon = {
                                TabIconWithOptionalBadge(
                                    tab = tab,
                                    selected = selected,
                                    activeDownloadCount = downloadsState.activeCount
                                )
                            },
                            label = if (isTv) null else {
                                {
                                    Text(
                                        text = stringResource(tab.labelRes),
                                        style = MaterialTheme.typography.labelSmall
                                    )
                                }
                            },
                            colors = NavigationRailItemDefaults.colors(
                                selectedIconColor = MaterialTheme.colorScheme.primary,
                                selectedTextColor = MaterialTheme.colorScheme.primary,
                                indicatorColor = MaterialTheme.colorScheme.primaryContainer,
                                unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant,
                                unselectedTextColor = MaterialTheme.colorScheme.onSurfaceVariant
                            ),
                            modifier = (Modifier
                                .testTag(tab.testTag)
                            ).then(
                                if (isTv && tab == TopLevelTabs.first()) {
                                    Modifier.focusRequester(firstTabFocusRequester)
                                } else {
                                    Modifier
                                }
                            )
                        )
                    }
                    if (isTv) {
                        Spacer(Modifier.weight(1f))
                        NavigationRailItem(
                            selected = currentRoute == NavRoutes.ROUTE_PROFILE,
                            onClick = { navController.navigate(NavRoutes.ROUTE_PROFILE) },
                            icon = {
                                Icon(
                                    imageVector = Icons.Rounded.Person,
                                    contentDescription = stringResource(R.string.profile_title),
                                    modifier = Modifier.size(30.dp)
                                )
                            },
                            label = null,
                            colors = NavigationRailItemDefaults.colors(
                                selectedIconColor = MaterialTheme.colorScheme.primary,
                                indicatorColor = MaterialTheme.colorScheme.primaryContainer,
                                unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant
                            ),
                            modifier = Modifier.padding(bottom = 16.dp)
                        )
                    }
                }
                if (!isTv) {
                    VerticalDivider(
                        thickness = 1.dp,
                        color = MaterialTheme.colorScheme.outlineVariant
                    )
                }
            }

            Scaffold(
                containerColor = MaterialTheme.colorScheme.background,
                contentWindowInsets = WindowInsets(0, 0, 0, 0),
                bottomBar = {
                    if (showChrome && !useRail) {
                        Column(modifier = Modifier.fillMaxWidth()) {
                            HorizontalDivider(
                                thickness = 1.dp,
                                color = MaterialTheme.colorScheme.outlineVariant
                            )
                            NavigationBar(
                                containerColor = MaterialTheme.colorScheme.surface,
                                tonalElevation = 0.dp,
                                windowInsets = WindowInsets.navigationBars
                            ) {
                                TopLevelTabs.forEach { tab ->
                                    val selected = currentRoute == tab.route
                                    NavigationBarItem(
                                        selected = selected,
                                        onClick = { selectTab(tab.route) },
                                        icon = {
                                            TabIconWithOptionalBadge(
                                                tab = tab,
                                                selected = selected,
                                                activeDownloadCount = downloadsState.activeCount
                                            )
                                        },
                                        label = {
                                            Text(
                                                text = stringResource(tab.labelRes),
                                                style = MaterialTheme.typography.labelSmall
                                            )
                                        },
                                        colors = NavigationBarItemDefaults.colors(
                                            selectedIconColor = MaterialTheme.colorScheme.primary,
                                            selectedTextColor = MaterialTheme.colorScheme.primary,
                                            indicatorColor = MaterialTheme.colorScheme.primaryContainer,
                                            unselectedIconColor = MaterialTheme.colorScheme.onSurfaceVariant,
                                            unselectedTextColor = MaterialTheme.colorScheme.onSurfaceVariant
                                        ),
                                        modifier = (Modifier
                                            .testTag(tab.testTag)
                                            .border(
                                                width = if (selected) 2.dp else 0.dp,
                                                color = MaterialTheme.colorScheme.primary,
                                                shape = RoundedCornerShape(12.dp)
                                            )
                                        ).then(
                                            if (isTv && tab == TopLevelTabs.first()) {
                                                Modifier.focusRequester(firstTabFocusRequester)
                                            } else {
                                                Modifier
                                            }
                                        )
                                    )
                                }
                            }
                        }
                    }
                },
                modifier = Modifier.weight(1f)
            ) { innerPadding ->
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                ) {
                    AnimatedVisibility(
                        visible = showOfflineBanner,
                        enter = expandVertically() + fadeIn(),
                        exit = shrinkVertically() + fadeOut()
                    ) {
                        OfflineModeBanner(
                            onGoToDownloads = { selectTab(NavRoutes.ROUTE_DOWNLOADS) }
                        )
                    }

                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxWidth()
                    ) {
                        NavHost(
                            navController = navController,
                            startDestination = NavRoutes.ROUTE_SPLASH
                        ) {
                            composable(NavRoutes.ROUTE_SPLASH) {
                                val splashVm: SplashViewModel = viewModel(
                                    factory = remember(repository) {
                                        SimpleViewModelFactory { SplashViewModel(repository) }
                                    }
                                )
                                SplashScreen(
                                    viewModel = splashVm,
                                    onNavigateHome = {
                                        navController.navigate(NavRoutes.ROUTE_HOME) {
                                            popUpTo(NavRoutes.ROUTE_SPLASH) { inclusive = true }
                                        }
                                        if (!deepLinkConsumed && !initialDeepLinkKey.isNullOrBlank()) {
                                            deepLinkConsumed = true
                                            val seed = MediaTitle(
                                                id = initialDeepLinkKey,
                                                slug = initialDeepLinkKey
                                            )
                                            repository.cacheTitle(seed)
                                            val encoded = Uri.encode(seed.detailKey)
                                            navController.navigate("${NavRoutes.ROUTE_DETAIL}/$encoded")
                                        }
                                    },
                                    onOpenDebug = {
                                        navController.navigate(NavRoutes.ROUTE_DEBUG)
                                    }
                                )
                            }

                            composable(NavRoutes.ROUTE_HOME) {
                                HomeScreen(
                                    viewModel = homeViewModel,
                                    continueWatching = continueWatching,
                                    watchlist = watchlist,
                                    bookmarkedKeys = bookmarkedKeys,
                                    genreCounts = genreCounts,
                                    isKidsMode = preferences.kidsModeEnabled,
                                    applyHeaderStatusBarPadding = !showOfflineBanner,
                                    onToggleBookmark = { item ->
                                        scope.launch { userLibrary.toggleBookmark(item) }
                                    },
                                    onResumeWatching = { entry ->
                                        repository.setPlaybackPayload(
                                            PlaybackPayload(
                                                titleKey = entry.titleKey,
                                                title = entry.title,
                                                subtitle = entry.subtitle,
                                                posterUrl = entry.posterUrl,
                                                backdropUrl = entry.backdropUrl,
                                                streams = listOf(
                                                    StreamSource(
                                                        label = entry.streamLabel,
                                                        url = entry.streamUrl
                                                    )
                                                ),
                                                resumePositionMs = entry.positionMs
                                            )
                                        )
                                        navController.navigate(NavRoutes.ROUTE_PLAYER)
                                    },
                                    onRemoveContinueWatching = { key ->
                                        scope.launch { userLibrary.removeWatchProgress(key) }
                                    },
                                    onOpenWatchlist = {
                                        navController.navigate(NavRoutes.ROUTE_WATCHLIST)
                                    },
                                    onOpenProfile = {
                                        navController.navigate(NavRoutes.ROUTE_PROFILE)
                                    },
                                    onOpenImdbHub = { tab ->
                                        navController.navigate("${NavRoutes.ROUTE_IMDB_HUB}/${tab.routeArg}")
                                    },
                                    onTitleClick = ::openDetail,
                                    onSeeAllClick = { row ->
                                        repository.setSeeAllRow(row)
                                        navController.navigate(NavRoutes.ROUTE_SEE_ALL)
                                    },
                                    onOpenDebug = {
                                        navController.navigate(NavRoutes.ROUTE_DEBUG)
                                    },
                                    modifier = Modifier
                                )
                            }

                            composable(NavRoutes.ROUTE_MOVIES) {
                                BrowseScreen(
                                    title = stringResource(R.string.browse_movies_title),
                                    viewModel = moviesViewModel,
                                    bookmarkedKeys = bookmarkedKeys,
                                    watchedKeys = watchedKeys,
                                    isKidsMode = preferences.kidsModeEnabled,
                                    onToggleBookmark = { item ->
                                        scope.launch { userLibrary.toggleBookmark(item) }
                                    },
                                    onTitleClick = ::openDetail,
                                    modifier = tabContentModifier
                                )
                            }

                            composable(NavRoutes.ROUTE_SERIES) {
                                BrowseScreen(
                                    title = stringResource(R.string.browse_series_title),
                                    viewModel = seriesViewModel,
                                    bookmarkedKeys = bookmarkedKeys,
                                    watchedKeys = watchedKeys,
                                    isKidsMode = preferences.kidsModeEnabled,
                                    onToggleBookmark = { item ->
                                        scope.launch { userLibrary.toggleBookmark(item) }
                                    },
                                    onTitleClick = ::openDetail,
                                    modifier = tabContentModifier
                                )
                            }

                            composable(NavRoutes.ROUTE_SEARCH) {
                                val cachedPool = remember(currentRoute, watchlist, continueWatching) {
                                    repository.getAllCachedTitles()
                                }
                                SearchScreen(
                                    viewModel = searchViewModel,
                                    recentSearches = recentSearches,
                                    cachedPool = cachedPool,
                                    isKidsMode = preferences.kidsModeEnabled,
                                    onRecordSearch = { query ->
                                        scope.launch { userLibrary.addRecentSearch(query) }
                                    },
                                    onRemoveRecentSearch = { query ->
                                        scope.launch { userLibrary.removeRecentSearch(query) }
                                    },
                                    onClearRecentSearches = {
                                        scope.launch { userLibrary.clearRecentSearches() }
                                    },
                                    onTitleClick = ::openDetail,
                                    modifier = tabContentModifier
                                )
                            }

                            composable(NavRoutes.ROUTE_DOWNLOADS) {
                                DownloadsScreen(
                                    viewModel = downloadsViewModel,
                                    onPlayOffline = { payload ->
                                        repository.setPlaybackPayload(payload)
                                        navController.navigate(NavRoutes.ROUTE_PLAYER)
                                    },
                                    modifier = Modifier.statusBarsPadding()
                                )
                            }

                            composable(NavRoutes.ROUTE_WATCHLIST) {
                                WatchlistScreen(
                                    items = watchlist,
                                    onBack = { navController.popBackStack() },
                                    onTitleClick = ::openDetail
                                )
                            }

                            composable(NavRoutes.ROUTE_WATCHED) {
                                WatchlistScreen(
                                    items = watchedTitles,
                                    onBack = { navController.popBackStack() },
                                    onTitleClick = ::openDetail,
                                    headerTitle = stringResource(R.string.watched_title),
                                    emptyTitle = stringResource(R.string.watched_empty_title),
                                    emptySubtitle = stringResource(R.string.watched_empty_subtitle),
                                    gridTestTag = "watched_grid"
                                )
                            }

                            composable(NavRoutes.ROUTE_PROFILE) {
                                ProfileScreen(
                                    watchlistCount = watchlist.size,
                                    continueCount = continueWatching.size,
                                    watchedCount = watchedKeys.size,
                                    downloadsCount = downloadsState.allEntries.size,
                                    genreCounts = genreCounts,
                                    isKidsMode = preferences.kidsModeEnabled,
                                    onToggleKidsMode = ::handleToggleKidsMode,
                                    onOpenWatchlist = { navController.navigate(NavRoutes.ROUTE_WATCHLIST) },
                                    onOpenDownloads = {
                                        navController.popBackStack()
                                        selectTab(NavRoutes.ROUTE_DOWNLOADS)
                                    },
                                    onOpenSettings = { navController.navigate(NavRoutes.ROUTE_SETTINGS) },
                                    onOpenWatched = { navController.navigate(NavRoutes.ROUTE_WATCHED) },
                                    onOpenContinueWatching = {
                                        navController.popBackStack()
                                        selectTab(NavRoutes.ROUTE_HOME)
                                    },
                                    onBack = { navController.popBackStack() }
                                )
                            }

                            composable(NavRoutes.ROUTE_SETTINGS) {
                                val appContext = LocalContext.current.applicationContext
                                val authRepository = remember(appContext) { com.example.data.auth.AuthRepository(appContext) }
                                val syncRepository = remember(authRepository) {
                                    com.example.data.sync.SyncRepository(appContext, authRepository, userLibrary)
                                }
                                var authRefresh by remember { mutableStateOf(0) }
                                SettingsScreen(
                                    preferences = preferences,
                                    onUpdatePreferences = { transform ->
                                        val next = transform(preferences)
                                        scope.launch { userLibrary.updatePreferences(transform) }
                                        NewEpisodesWorker.setEnabled(
                                            appContext,
                                            next.newEpisodesNotifications
                                        )
                                    },
                                    onToggleKidsMode = ::handleToggleKidsMode,
                                    onClearApiCache = { repository.clearCache() },
                                    onOpenDebug = { navController.navigate(NavRoutes.ROUTE_DEBUG) },
                                    onBack = { navController.popBackStack() },
                                    authRepository = authRepository,
                                    syncRepository = syncRepository,
                                    onAuthChanged = { authRefresh++ },
                                    authVersion = authRefresh
                                )
                            }

                            composable(NavRoutes.ROUTE_SEE_ALL) {
                                SeeAllScreen(
                                    row = repository.activeSeeAllRow,
                                    onBack = { navController.popBackStack() },
                                    onTitleClick = ::openDetail
                                )
                            }

                            composable(
                                route = "${NavRoutes.ROUTE_DETAIL}/{key}",
                                arguments = listOf(navArgument("key") { type = NavType.StringType })
                            ) { entry ->
                                val rawKey = entry.arguments?.getString("key").orEmpty()
                                val decodedKey = remember(rawKey) { Uri.decode(rawKey) }
                                val detailVm: DetailViewModel = viewModel(
                                    key = "detail_$decodedKey",
                                    factory = remember(repository, decodedKey) {
                                        SimpleViewModelFactory { DetailViewModel(repository, decodedKey) }
                                    }
                                )
                                val savedProgress = remember(continueWatching, decodedKey) {
                                    continueWatching.firstOrNull { it.titleKey == decodedKey }
                                }
                                val cachedCatalog = remember(decodedKey) {
                                    repository.getAllCachedTitles()
                                }
                                DetailScreen(
                                    viewModel = detailVm,
                                    isBookmarked = decodedKey in bookmarkedKeys,
                                    savedProgress = savedProgress,
                                    watchedKeys = watchedKeys,
                                    episodeProgress = episodeProgress,
                                    userReview = userReviews[decodedKey],
                                    cachedCatalog = cachedCatalog,
                                    onSaveReview = { rating, note ->
                                        scope.launch { userLibrary.saveUserReview(decodedKey, rating, note) }
                                    },
                                    onClearReview = {
                                        scope.launch { userLibrary.deleteUserReview(decodedKey) }
                                    },
                                    onToggleBookmark = { item ->
                                        scope.launch { userLibrary.toggleBookmark(item) }
                                    },
                                    onRelatedTitleClick = ::openDetail,
                                    onBack = { navController.popBackStack() },
                                    onPlay = { payload ->
                                        repository.setPlaybackPayload(payload)
                                        navController.navigate(NavRoutes.ROUTE_PLAYER)
                                    },
                                    onDownload = { title, subtitle, posterUrl, qualityLabel, audioTag, url, subtitleUrl, onResult ->
                                        downloadsViewModel.startDownload(
                                            title = title,
                                            subtitle = subtitle,
                                            posterUrl = posterUrl,
                                            qualityLabel = qualityLabel,
                                            audioTag = audioTag,
                                            sourceUrl = url,
                                            subtitleUrl = subtitleUrl,
                                            wifiOnly = preferences.wifiOnlyDownloads,
                                            onResult = onResult
                                        )
                                    }
                                )
                            }

                            composable(NavRoutes.ROUTE_PLAYER) {
                                PlayerScreen(
                                    payload = repository.activePlaybackPayload,
                                    preferences = preferences,
                                    onUpdatePreferences = { transform ->
                                        scope.launch { userLibrary.updatePreferences(transform) }
                                    },
                                    onSaveProgress = { entry ->
                                        scope.launch { userLibrary.saveWatchProgress(entry) }
                                    },
                                    onBack = { navController.popBackStack() }
                                )
                            }

                            composable(NavRoutes.ROUTE_DEBUG) {
                                val debugVm: DebugViewModel = viewModel(
                                    factory = remember(repository) {
                                        SimpleViewModelFactory { DebugViewModel(repository) }
                                    }
                                )
                                DebugScreen(
                                    viewModel = debugVm,
                                    onBack = { navController.popBackStack() }
                                )
                            }

                            composable(
                                route = "${NavRoutes.ROUTE_IMDB_HUB}/{tab}",
                                arguments = listOf(navArgument("tab") { type = NavType.StringType })
                            ) { entry ->
                                val tabArg = entry.arguments?.getString("tab")
                                val initialTab = remember(tabArg) { ImdbHubTab.fromArg(tabArg) }
                                val imdbVm: ImdbHubViewModel = viewModel(
                                    key = "imdb_hub_${initialTab.routeArg}",
                                    factory = remember(imdbRepository, initialTab) {
                                        SimpleViewModelFactory { ImdbHubViewModel(imdbRepository, initialTab) }
                                    }
                                )
                                ImdbCinemaHubScreen(
                                    viewModel = imdbVm,
                                    onSearchInApp = { query ->
                                        searchViewModel.onQueryChange(query)
                                        navController.popBackStack()
                                        selectTab(NavRoutes.ROUTE_SEARCH)
                                    },
                                    onBack = { navController.popBackStack() }
                                )
                            }
                        }
                    }
                }
            }
        }
    }
    }

    if (showExitDialog) {
        val exitFocusRequester = remember { FocusRequester() }
        LaunchedEffect(showExitDialog) { runCatching { exitFocusRequester.requestFocus() } }
        androidx.compose.material3.AlertDialog(
            onDismissRequest = { showExitDialog = false },
            title = { Text(text = stringResource(R.string.app_name)) },
            text = { Text(text = stringResource(R.string.exit_dialog_message)) },
            confirmButton = {
                TextButton(
                    onClick = {
                        showExitDialog = false
                        (context as? Activity)?.finish()
                    },
                    modifier = Modifier.focusRequester(exitFocusRequester)
                ) { Text(text = stringResource(R.string.exit_dialog_confirm)) }
            },
            dismissButton = {
                TextButton(onClick = { showExitDialog = false }) { Text(text = stringResource(R.string.action_close)) }
            }
        )
    }

    if (showKidsExitPinDialog) {
        ParentalPinDialog(
            title = stringResource(R.string.kids_pin_enter_title),
            subtitle = stringResource(R.string.kids_pin_enter_subtitle),
            expectedPin = preferences.parentalPin,
            onSuccess = {
                showKidsExitPinDialog = false
                scope.launch {
                    userLibrary.updatePreferences { it.copy(kidsModeEnabled = false) }
                }
            },
            onDismiss = { showKidsExitPinDialog = false }
        )
    }
}

@Composable
private fun OfflineModeBanner(
    onGoToDownloads: () -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .fillMaxWidth()
            .statusBarsPadding()
            .testTag("offline_mode_banner")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.weight(1f)
            ) {
                Icon(
                    imageVector = Icons.Rounded.WifiOff,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = stringResource(R.string.offline_banner_message),
                    style = MaterialTheme.typography.labelLarge,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }

            Spacer(Modifier.width(8.dp))

            Surface(
                onClick = onGoToDownloads,
                color = MaterialTheme.colorScheme.primary,
                shape = RoundedCornerShape(10.dp),
                modifier = Modifier.testTag("offline_go_downloads_button")
            ) {
                Text(
                    text = stringResource(R.string.offline_go_downloads),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onPrimary,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                )
            }
        }
    }
}

@Composable
private fun TabIconWithOptionalBadge(
    tab: BottomTab,
    selected: Boolean,
    activeDownloadCount: Int
) {
    val iconVector = if (selected) tab.selectedIcon else tab.unselectedIcon
    val desc = stringResource(tab.labelRes)
    if (tab.route == NavRoutes.ROUTE_DOWNLOADS && activeDownloadCount > 0) {
        BadgedBox(
            badge = {
                Badge(
                    containerColor = MaterialTheme.colorScheme.primary,
                    contentColor = MaterialTheme.colorScheme.onPrimary
                ) {
                    Text("$activeDownloadCount")
                }
            }
        ) {
            Icon(imageVector = iconVector, contentDescription = desc)
        }
    } else {
        Icon(
            imageVector = iconVector,
            contentDescription = desc,
            modifier = Modifier.size(if (LocalTvMode.current) 30.dp else 24.dp)
        )
    }
}
