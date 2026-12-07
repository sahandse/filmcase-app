package com.example.features.home

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items as gridItems
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.BookmarkBorder
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.MovieFilter
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import coil.compose.SubcomposeAsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.model.HomeFeed
import com.example.data.model.HomeRow
import com.example.data.model.ImdbHubTab
import com.example.data.model.MediaTitle
import com.example.data.model.UiState
import com.example.data.model.WatchProgressEntry
import com.example.ui.components.BrandLogoHeader
import com.example.ui.components.CardShape
import com.example.ui.components.DubSubBadgeRow
import com.example.ui.components.EmptyStateView
import com.example.ui.components.ErrorStateView
import com.example.ui.components.HomeFeedSkeleton
import com.example.ui.components.PosterCard
import com.example.ui.components.PosterFallbackPlaceholder
import com.example.ui.components.ShimmerBox
import com.example.ui.components.rememberSecretTapTrigger
import com.example.ui.theme.ObsidianBlack
import com.example.ui.theme.RatingGold
import com.example.ui.viewmodel.HomeViewModel
import kotlinx.coroutines.delay

@Composable
fun HomeScreen(
    viewModel: HomeViewModel,
    continueWatching: List<WatchProgressEntry>,
    watchlist: List<MediaTitle>,
    bookmarkedKeys: Set<String>,
    genreCounts: Map<String, Int>,
    isKidsMode: Boolean = false,
    applyHeaderStatusBarPadding: Boolean = true,
    onToggleBookmark: (MediaTitle) -> Unit,
    onResumeWatching: (WatchProgressEntry) -> Unit,
    onRemoveContinueWatching: (String) -> Unit,
    onOpenWatchlist: () -> Unit,
    onOpenProfile: () -> Unit,
    onOpenImdbHub: (ImdbHubTab) -> Unit,
    onTitleClick: (MediaTitle) -> Unit,
    onSeeAllClick: (HomeRow) -> Unit,
    onOpenDebug: () -> Unit,
    modifier: Modifier = Modifier
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val liveSearchQuery by viewModel.liveSearchQuery.collectAsStateWithLifecycle()
    val liveSearchResults by viewModel.liveSearchResults.collectAsStateWithLifecycle()
    val isLiveSearching by viewModel.isLiveSearching.collectAsStateWithLifecycle()
    val isSearchActive = liveSearchQuery.isNotBlank()
    val focusManager = LocalFocusManager.current

    BackHandler(enabled = isSearchActive) {
        viewModel.clearLiveSearch()
        focusManager.clearFocus()
    }

    val secretTap = rememberSecretTapTrigger(onTriggered = onOpenDebug)
    val listState = rememberLazyListState()
    val isScrolled by remember {
        derivedStateOf {
            listState.firstVisibleItemIndex > 0 || listState.firstVisibleItemScrollOffset > 72
        }
    }
    val hasHeroOverlay = !isSearchActive &&
        uiState is UiState.Success &&
        (uiState as UiState.Success<HomeFeed>).data.banners.isNotEmpty()
    val headerBgColor by animateColorAsState(
        targetValue = if (!hasHeroOverlay || isScrolled || isSearchActive) {
            MaterialTheme.colorScheme.background.copy(alpha = 0.97f)
        } else {
            Color.Transparent
        },
        label = "home_header_bg"
    )

    BoxWithConstraints(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        val isCompactPortrait = maxWidth < 600.dp
        val gridColumns = when {
            maxWidth >= 840.dp -> 5
            maxWidth >= 600.dp -> 4
            else -> 3
        }
        val heroHeight = if (isCompactPortrait) {
            (maxHeight * 0.85f).coerceIn(580.dp, 760.dp)
        } else {
            (maxHeight * 0.78f).coerceIn(520.dp, 680.dp)
        }

        if (isSearchActive) {
            HomeLiveSearchResultsPane(
                query = liveSearchQuery,
                results = if (isKidsMode) liveSearchResults.filter { it.isKidsFriendly } else liveSearchResults,
                isSearching = isLiveSearching,
                columns = gridColumns,
                applyStatusBarPadding = applyHeaderStatusBarPadding,
                onTitleClick = { title ->
                    focusManager.clearFocus()
                    onTitleClick(title)
                },
                onClearSearch = {
                    viewModel.clearLiveSearch()
                    focusManager.clearFocus()
                }
            )
        } else {
            when (val state = uiState) {
                is UiState.Loading -> Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                        .padding(top = 122.dp)
                ) {
                    HomeFeedSkeleton()
                }
                is UiState.Error -> Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                        .padding(top = 122.dp)
                ) {
                    ErrorStateView(
                        message = state.message,
                        onRetry = { viewModel.loadHome() }
                    )
                }
                is UiState.Empty -> Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                        .padding(top = 122.dp)
                ) {
                    EmptyStateView(
                        icon = Icons.Rounded.MovieFilter,
                        title = stringResource(R.string.home_empty_title),
                        subtitle = stringResource(R.string.home_empty_subtitle),
                        actionLabel = stringResource(R.string.action_retry),
                        onAction = { viewModel.loadHome() }
                    )
                }
                is UiState.Success -> HomeFeedContent(
                    feed = state.data,
                    listState = listState,
                    heroHeight = heroHeight,
                    preferPortraitArtwork = isCompactPortrait,
                    continueWatching = continueWatching,
                    watchlist = watchlist,
                    bookmarkedKeys = bookmarkedKeys,
                    genreCounts = genreCounts,
                    isKidsMode = isKidsMode,
                    onToggleBookmark = onToggleBookmark,
                    onResumeWatching = onResumeWatching,
                    onRemoveContinueWatching = onRemoveContinueWatching,
                    onOpenWatchlist = onOpenWatchlist,
                    onOpenImdbHub = onOpenImdbHub,
                    onTitleClick = onTitleClick,
                    onSeeAllClick = onSeeAllClick
                )
            }
        }

        // Floating Translucent Header + Live Search Bar over the Full-Bleed Hero Slider
        Column(
            modifier = Modifier
                .align(Alignment.TopCenter)
                .fillMaxWidth()
                .background(
                    if (headerBgColor != Color.Transparent) {
                        Brush.verticalGradient(listOf(headerBgColor, headerBgColor))
                    } else {
                        Brush.verticalGradient(
                            0.0f to ObsidianBlack.copy(alpha = 0.78f),
                            0.65f to ObsidianBlack.copy(alpha = 0.42f),
                            1.0f to Color.Transparent
                        )
                    }
                )
                .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                .padding(bottom = 8.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            BrandLogoHeader(
                onLogoClick = secretTap,
                trailing = {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(2.dp)
                    ) {
                        IconButton(
                            onClick = onOpenProfile,
                            modifier = Modifier.testTag("home_profile_button")
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Person,
                                contentDescription = stringResource(R.string.profile_title),
                                tint = Color.White.copy(alpha = 0.9f)
                            )
                        }
                        IconButton(
                            onClick = { viewModel.loadHome() },
                            modifier = Modifier.testTag("home_refresh_button")
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Refresh,
                                contentDescription = stringResource(R.string.action_refresh),
                                tint = Color.White.copy(alpha = 0.9f)
                            )
                        }
                    }
                }
            )

            HomeLiveSearchBar(
                query = liveSearchQuery,
                isSearching = isLiveSearching,
                elevatedSolid = isScrolled || isSearchActive || !hasHeroOverlay,
                onQueryChange = { viewModel.onLiveSearchQueryChange(it) },
                onClear = {
                    viewModel.clearLiveSearch()
                    focusManager.clearFocus()
                },
                onDone = { focusManager.clearFocus() },
                modifier = Modifier.padding(horizontal = 16.dp)
            )
        }
    }
}

@Composable
private fun HomeLiveSearchBar(
    query: String,
    isSearching: Boolean,
    elevatedSolid: Boolean,
    onQueryChange: (String) -> Unit,
    onClear: () -> Unit,
    onDone: () -> Unit,
    modifier: Modifier = Modifier
) {
    val isActive = query.isNotBlank()
    val containerColor = when {
        isActive -> MaterialTheme.colorScheme.surface
        elevatedSolid -> MaterialTheme.colorScheme.surface.copy(alpha = 0.94f)
        else -> ObsidianBlack.copy(alpha = 0.56f)
    }
    val borderColor = when {
        isActive -> MaterialTheme.colorScheme.primary.copy(alpha = 0.8f)
        elevatedSolid -> MaterialTheme.colorScheme.outlineVariant
        else -> Color.White.copy(alpha = 0.22f)
    }

    Surface(
        color = containerColor,
        shape = RoundedCornerShape(14.dp),
        border = BorderStroke(1.dp, borderColor),
        modifier = modifier
            .fillMaxWidth()
            .height(48.dp)
            .testTag("home_live_search_bar")
    ) {
        Row(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Icon(
                imageVector = Icons.Rounded.Search,
                contentDescription = stringResource(R.string.nav_search),
                tint = if (isActive) MaterialTheme.colorScheme.primary else Color.White.copy(alpha = 0.78f),
                modifier = Modifier.size(20.dp)
            )

            Box(
                modifier = Modifier.weight(1f),
                contentAlignment = Alignment.CenterStart
            ) {
                if (query.isEmpty()) {
                    Text(
                        text = stringResource(R.string.home_live_search_hint),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Color.White.copy(alpha = 0.65f),
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
                BasicTextField(
                    value = query,
                    onValueChange = onQueryChange,
                    singleLine = true,
                    textStyle = MaterialTheme.typography.bodyMedium.copy(
                        color = Color.White
                    ),
                    cursorBrush = SolidColor(MaterialTheme.colorScheme.primary),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                    keyboardActions = KeyboardActions(onSearch = { onDone() }),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("home_live_search_input")
                )
            }

            if (isSearching) {
                CircularProgressIndicator(
                    modifier = Modifier.size(16.dp),
                    strokeWidth = 2.dp,
                    color = MaterialTheme.colorScheme.primary
                )
            }

            AnimatedVisibility(
                visible = isActive,
                enter = fadeIn(),
                exit = fadeOut()
            ) {
                IconButton(
                    onClick = onClear,
                    modifier = Modifier
                        .size(36.dp)
                        .testTag("home_live_search_clear")
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_clear),
                        tint = Color.White.copy(alpha = 0.85f),
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun HomeLiveSearchResultsPane(
    query: String,
    results: List<MediaTitle>,
    isSearching: Boolean,
    columns: Int,
    applyStatusBarPadding: Boolean,
    onTitleClick: (MediaTitle) -> Unit,
    onClearSearch: () -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .then(if (applyStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
            .padding(top = 122.dp)
            .testTag("home_live_search_results_pane")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = stringResource(R.string.home_live_search_results, results.size),
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Bold
            )
            if (isSearching) {
                Text(
                    text = stringResource(R.string.home_live_search_searching),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.primary
                )
            }
        }

        if (results.isEmpty() && !isSearching) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(horizontal = 16.dp),
                contentAlignment = Alignment.Center
            ) {
                EmptyStateView(
                    icon = Icons.Rounded.Search,
                    title = stringResource(R.string.home_live_search_empty_title, query.trim()),
                    subtitle = stringResource(R.string.home_live_search_empty_subtitle),
                    actionLabel = stringResource(R.string.action_clear),
                    onAction = onClearSearch
                )
            }
        } else {
            LazyVerticalGrid(
                columns = GridCells.Fixed(columns),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 4.dp, bottom = 32.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
                modifier = Modifier
                    .fillMaxSize()
                    .testTag("home_live_search_grid")
            ) {
                gridItems(
                    items = results,
                    key = { "live_${it.detailKey}" }
                ) { item ->
                    PosterCard(
                        item = item,
                        onClick = { onTitleClick(item) }
                    )
                }
            }
        }
    }
}

@Composable
private fun HomeFeedContent(
    feed: HomeFeed,
    listState: LazyListState,
    heroHeight: Dp,
    preferPortraitArtwork: Boolean,
    continueWatching: List<WatchProgressEntry>,
    watchlist: List<MediaTitle>,
    bookmarkedKeys: Set<String>,
    genreCounts: Map<String, Int>,
    isKidsMode: Boolean,
    onToggleBookmark: (MediaTitle) -> Unit,
    onResumeWatching: (WatchProgressEntry) -> Unit,
    onRemoveContinueWatching: (String) -> Unit,
    onOpenWatchlist: () -> Unit,
    onOpenImdbHub: (ImdbHubTab) -> Unit,
    onTitleClick: (MediaTitle) -> Unit,
    onSeeAllClick: (HomeRow) -> Unit
) {
    var selectedMood by remember { mutableStateOf(HomeMoodFilter.ALL) }

    val visibleBanners = remember(feed.banners, isKidsMode, selectedMood) {
        val base = if (isKidsMode) feed.banners.filter { it.isKidsFriendly } else feed.banners
        val filtered = base.filter { matchesMoodFilter(it, selectedMood) }
        if (filtered.isNotEmpty()) filtered else base
    }

    val visibleRows = remember(feed.rows, isKidsMode, selectedMood) {
        feed.rows.mapNotNull { row ->
            val items = row.items.filter { item ->
                (!isKidsMode || item.isKidsFriendly) && matchesMoodFilter(item, selectedMood)
            }
            if (items.isEmpty()) null else row.copy(items = items)
        }
    }

    val allVisibleTitles = remember(visibleBanners, visibleRows) {
        (visibleBanners + visibleRows.flatMap { it.items }).distinctBy { it.detailKey }
    }

    val topTenItems = remember(allVisibleTitles) {
        allVisibleTitles
            .sortedWith(compareByDescending<MediaTitle> { it.numericRating }.thenByDescending { it.numericYear })
            .take(10)
    }

    val personalizedRecommendations = remember(allVisibleTitles, genreCounts) {
        if (genreCounts.isEmpty()) emptyList()
        else {
            val topGenres = genreCounts.entries
                .sortedByDescending { it.value }
                .take(3)
                .map { it.key.lowercase() }
                .toSet()
            allVisibleTitles
                .filter { title -> title.genres.any { it.lowercase() in topGenres } }
                .sortedByDescending { title ->
                    title.genres.sumOf { g -> genreCounts[g] ?: 0 }
                }
                .take(12)
        }
    }

    val visibleWatchlist = remember(watchlist, isKidsMode) {
        if (isKidsMode) watchlist.filter { it.isKidsFriendly } else watchlist
    }

    LazyColumn(
        state = listState,
        modifier = Modifier
            .fillMaxSize()
            .testTag("home_feed_list"),
        contentPadding = PaddingValues(top = 0.dp, bottom = 32.dp),
        verticalArrangement = Arrangement.spacedBy(24.dp)
    ) {
        // Large Full-Bleed Cinematic Hero Slider
        if (visibleBanners.isNotEmpty()) {
            item(key = "hero_banners") {
                HeroBannerCarousel(
                    banners = visibleBanners,
                    heroHeight = heroHeight,
                    preferPortraitArtwork = preferPortraitArtwork,
                    bookmarkedKeys = bookmarkedKeys,
                    onBannerClick = onTitleClick,
                    onToggleBookmark = onToggleBookmark
                )
            }
        } else {
            item(key = "header_top_spacer") {
                Spacer(Modifier.statusBarsPadding().height(122.dp))
            }
        }

        // Quick Mood / Category Shortcuts Strip (zero-API instant filter)
        if (!isKidsMode) {
            item(key = "mood_shortcuts") {
                HomeQuickShortcutsStrip(
                    selected = selectedMood,
                    onSelect = { selectedMood = it }
                )
            }
        }

        // IMDb Cinema Hub: Box Office | Release Calendar | Movie News
        item(key = "imdb_cinema_hub_strip") {
            HomeImdbCinemaHubStrip(onOpenTab = onOpenImdbHub)
        }

        // Filimo-style Continue Watching Row
        if (continueWatching.isNotEmpty() && selectedMood == HomeMoodFilter.ALL && !isKidsMode) {
            item(key = "continue_watching_row") {
                ContinueWatchingSection(
                    entries = continueWatching,
                    onResumeClick = onResumeWatching,
                    onRemoveClick = onRemoveContinueWatching
                )
            }
        }

        // Top 10 Numbered Cinema Rail
        if (topTenItems.size >= 3) {
            item(key = "top_ten_row") {
                TopTenRailSection(
                    items = topTenItems,
                    onTitleClick = onTitleClick
                )
            }
        }

        // Local Taste-Based Personalized Recommendations
        if (personalizedRecommendations.size >= 3 && selectedMood == HomeMoodFilter.ALL) {
            item(key = "for_you_row") {
                HomeRowSection(
                    row = HomeRow(
                        id = "for_you_taste",
                        title = stringResource(R.string.home_for_you_title),
                        items = personalizedRecommendations
                    ),
                    onTitleClick = onTitleClick,
                    onSeeAllClick = {
                        onSeeAllClick(
                            HomeRow(
                                id = "for_you_taste",
                                title = "پیشنهاد بر اساس سلیقه شما",
                                items = personalizedRecommendations
                            )
                        )
                    }
                )
            }
        }

        // Watchlist ("My List") quick row when user saved items
        if (visibleWatchlist.isNotEmpty() && selectedMood == HomeMoodFilter.ALL) {
            item(key = "watchlist_home_row") {
                HomeRowSection(
                    row = HomeRow(
                        id = "my_watchlist",
                        title = stringResource(R.string.watchlist_title),
                        items = visibleWatchlist.take(10)
                    ),
                    onTitleClick = onTitleClick,
                    onSeeAllClick = onOpenWatchlist
                )
            }
        }

        if (visibleRows.isEmpty() && visibleBanners.isEmpty()) {
            item(key = "filtered_empty_state") {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 48.dp)
                ) {
                    EmptyStateView(
                        icon = Icons.Rounded.MovieFilter,
                        title = stringResource(R.string.browse_empty_title),
                        subtitle = if (isKidsMode) stringResource(R.string.kids_mode_empty_subtitle)
                        else stringResource(R.string.browse_empty_subtitle),
                        actionLabel = if (selectedMood != HomeMoodFilter.ALL) stringResource(R.string.filter_reset) else null,
                        onAction = if (selectedMood != HomeMoodFilter.ALL) {
                            { selectedMood = HomeMoodFilter.ALL }
                        } else null
                    )
                }
            }
        } else {
            items(
                items = visibleRows,
                key = { row -> row.id }
            ) { row ->
                HomeRowSection(
                    row = row,
                    onTitleClick = onTitleClick,
                    onSeeAllClick = { onSeeAllClick(row) }
                )
            }
        }
    }
}

@Composable
private fun ContinueWatchingSection(
    entries: List<WatchProgressEntry>,
    onResumeClick: (WatchProgressEntry) -> Unit,
    onRemoveClick: (String) -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            text = stringResource(R.string.continue_watching_title),
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onBackground,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.padding(horizontal = 16.dp)
        )

        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("continue_watching_list")
        ) {
            items(items = entries, key = { it.titleKey }) { entry ->
                ContinueWatchingCard(
                    entry = entry,
                    onClick = { onResumeClick(entry) },
                    onRemove = { onRemoveClick(entry.titleKey) }
                )
            }
        }
    }
}

@Composable
private fun ContinueWatchingCard(
    entry: WatchProgressEntry,
    onClick: () -> Unit,
    onRemove: () -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .width(214.dp)
            .clip(CardShape)
            .clickable(onClick = onClick)
            .testTag("continue_card_${entry.titleKey}")
    ) {
        Column {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(116.dp)
                    .background(MaterialTheme.colorScheme.background)
            ) {
                SubcomposeAsyncImage(
                    model = ImageRequest.Builder(LocalContext.current)
                        .data(entry.backdropUrl ?: entry.posterUrl)
                        .crossfade(true)
                        .build(),
                    contentDescription = entry.title,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize(),
                    error = { PosterFallbackPlaceholder() }
                )

                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                0.0f to ObsidianBlack.copy(alpha = 0.25f),
                                1.0f to ObsidianBlack.copy(alpha = 0.85f)
                            )
                        )
                )

                Surface(
                    onClick = onRemove,
                    color = ObsidianBlack.copy(alpha = 0.72f),
                    shape = CircleShape,
                    modifier = Modifier
                        .align(Alignment.TopEnd)
                        .padding(6.dp)
                        .size(28.dp)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Rounded.Close,
                            contentDescription = stringResource(R.string.action_close),
                            tint = Color.White,
                            modifier = Modifier.size(16.dp)
                        )
                    }
                }

                Surface(
                    color = MaterialTheme.colorScheme.primary.copy(alpha = 0.92f),
                    shape = CircleShape,
                    modifier = Modifier
                        .align(Alignment.Center)
                        .size(40.dp)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Rounded.PlayArrow,
                            contentDescription = stringResource(R.string.continue_watching_resume),
                            tint = MaterialTheme.colorScheme.onPrimary,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                }

                if (entry.remainingMinutes > 0) {
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.78f),
                        shape = RoundedCornerShape(6.dp),
                        modifier = Modifier
                            .align(Alignment.BottomStart)
                            .padding(8.dp)
                    ) {
                        Text(
                            text = "${entry.remainingMinutes} دقیقه مانده",
                            style = MaterialTheme.typography.labelSmall,
                            color = Color.White,
                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }

                LinearProgressIndicator(
                    progress = { entry.progressFraction },
                    color = MaterialTheme.colorScheme.primary,
                    trackColor = Color.White.copy(alpha = 0.22f),
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .fillMaxWidth()
                        .height(3.dp)
                )
            }

            Column(
                modifier = Modifier.padding(horizontal = 10.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(2.dp)
            ) {
                Text(
                    text = entry.title,
                    style = MaterialTheme.typography.titleSmall,
                    color = MaterialTheme.colorScheme.onSurface,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                if (!entry.subtitle.isNullOrBlank()) {
                    Text(
                        text = entry.subtitle,
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }
    }
}

@Composable
private fun HeroBannerCarousel(
    banners: List<MediaTitle>,
    heroHeight: Dp,
    preferPortraitArtwork: Boolean,
    bookmarkedKeys: Set<String>,
    onBannerClick: (MediaTitle) -> Unit,
    onToggleBookmark: (MediaTitle) -> Unit
) {
    val pagerState = rememberPagerState(pageCount = { banners.size })

    LaunchedEffect(banners.size, pagerState.isScrollInProgress) {
        if (banners.size > 1 && !pagerState.isScrollInProgress) {
            delay(5500L)
            val next = (pagerState.currentPage + 1) % banners.size
            pagerState.animateScrollToPage(next)
        }
    }

    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        HorizontalPager(
            state = pagerState,
            contentPadding = PaddingValues(horizontal = 0.dp),
            pageSpacing = 0.dp,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("home_banner_pager")
        ) { page ->
            val banner = banners[page]
            HeroBannerCard(
                item = banner,
                heroHeight = heroHeight,
                preferPortraitArtwork = preferPortraitArtwork,
                isBookmarked = banner.detailKey in bookmarkedKeys,
                onClick = { onBannerClick(banner) },
                onBookmarkClick = { onToggleBookmark(banner) }
            )
        }

        if (banners.size > 1) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                repeat(banners.size) { index ->
                    val selected = pagerState.currentPage == index
                    val width by animateDpAsState(
                        targetValue = if (selected) 28.dp else 7.dp,
                        label = "indicator_width"
                    )
                    val color by animateColorAsState(
                        targetValue = if (selected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.outline,
                        label = "indicator_color"
                    )
                    Box(
                        modifier = Modifier
                            .height(6.dp)
                            .width(width)
                            .clip(CircleShape)
                            .background(color)
                    )
                }
            }
        }
    }
}

@Composable
private fun HeroBannerCard(
    item: MediaTitle,
    heroHeight: Dp,
    preferPortraitArtwork: Boolean,
    isBookmarked: Boolean,
    onClick: () -> Unit,
    onBookmarkClick: () -> Unit
) {
    val haptic = LocalHapticFeedback.current
    val artworkUrl = if (preferPortraitArtwork) {
        item.bestPosterImage ?: item.bestBannerImage
    } else {
        item.bestBannerImage ?: item.bestPosterImage
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(heroHeight)
            .background(ObsidianBlack)
            .clickable(onClick = onClick)
            .testTag("banner_card_${item.detailKey}")
    ) {
        SubcomposeAsyncImage(
            model = ImageRequest.Builder(LocalContext.current)
                .data(artworkUrl)
                .crossfade(true)
                .build(),
            contentDescription = item.displayTitle,
            contentScale = ContentScale.Crop,
            alignment = Alignment.TopCenter,
            modifier = Modifier.fillMaxSize(),
            loading = { ShimmerBox(modifier = Modifier.fillMaxSize(), cornerRadius = 0.dp) },
            error = { PosterFallbackPlaceholder() }
        )

        // Ultra-clean cinema scrim keeping ~65% of the giant hero artwork crisp and vibrant
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        0.0f to ObsidianBlack.copy(alpha = 0.42f),
                        0.15f to Color.Transparent,
                        0.66f to Color.Transparent,
                        0.86f to ObsidianBlack.copy(alpha = 0.78f),
                        1.0f to ObsidianBlack
                    )
                )
        )

        Column(
            modifier = Modifier
                .align(Alignment.BottomStart)
                .fillMaxWidth()
                .padding(horizontal = 18.dp, vertical = 14.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            // Compact Rating, Year, Dub/Sub & Genres row
            Row(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (!item.rating.isNullOrBlank()) {
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.78f),
                        shape = RoundedCornerShape(8.dp),
                        border = BorderStroke(0.8.dp, MaterialTheme.colorScheme.outlineVariant)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Star,
                                contentDescription = null,
                                tint = RatingGold,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = item.rating,
                                style = MaterialTheme.typography.labelMedium,
                                color = Color.White,
                                fontWeight = FontWeight.Bold
                            )
                        }
                    }
                }
                if (!item.year.isNullOrBlank()) {
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.78f),
                        shape = RoundedCornerShape(8.dp),
                        border = BorderStroke(0.8.dp, MaterialTheme.colorScheme.outlineVariant)
                    ) {
                        Text(
                            text = item.year,
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                        )
                    }
                }
                if (item.effectiveHasDubbed || item.effectiveHasSubtitle) {
                    DubSubBadgeRow(
                        isDubbed = item.effectiveHasDubbed,
                        hasSubtitle = item.effectiveHasSubtitle,
                        compact = true
                    )
                }
            }

            // Large Cinematic Title & Genre line
            Text(
                text = item.displayTitle,
                style = MaterialTheme.typography.headlineMedium,
                color = Color.White,
                fontWeight = FontWeight.ExtraBold,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis
            )

            val metaLine = buildList {
                if (!item.secondaryTitle.isNullOrBlank()) add(item.secondaryTitle!!)
                if (item.genres.isNotEmpty()) add(item.genres.take(2).joinToString(" • "))
            }.joinToString("  |  ")
            if (metaLine.isNotBlank()) {
                Text(
                    text = metaLine,
                    style = MaterialTheme.typography.bodySmall,
                    color = Color.White.copy(alpha = 0.78f),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }

            // Prominent Filimo-Style Play + Bookmark Action Row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 4.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Button(
                    onClick = onClick,
                    shape = CardShape,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.primary,
                        contentColor = MaterialTheme.colorScheme.onPrimary
                    ),
                    modifier = Modifier
                        .weight(1f)
                        .height(48.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.PlayArrow,
                        contentDescription = null,
                        modifier = Modifier.size(22.dp)
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(
                        text = stringResource(R.string.banner_play_watch),
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.Bold
                    )
                }

                Surface(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        onBookmarkClick()
                    },
                    shape = CardShape,
                    color = if (isBookmarked) MaterialTheme.colorScheme.primaryContainer
                    else ObsidianBlack.copy(alpha = 0.72f),
                    border = BorderStroke(
                        1.dp,
                        if (isBookmarked) MaterialTheme.colorScheme.primary
                        else Color.White.copy(alpha = 0.28f)
                    ),
                    modifier = Modifier
                        .size(48.dp)
                        .testTag("banner_bookmark_${item.detailKey}")
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = if (isBookmarked) Icons.Rounded.Bookmark
                            else Icons.Rounded.BookmarkBorder,
                            contentDescription = stringResource(R.string.action_bookmark),
                            tint = if (isBookmarked) MaterialTheme.colorScheme.primary else Color.White,
                            modifier = Modifier.size(22.dp)
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun HomeRowSection(
    row: HomeRow,
    onTitleClick: (MediaTitle) -> Unit,
    onSeeAllClick: () -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = row.title,
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Bold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.weight(1f)
            )
            TextButton(
                onClick = onSeeAllClick,
                contentPadding = PaddingValues(horizontal = 8.dp, vertical = 4.dp),
                modifier = Modifier.testTag("see_all_${row.id}")
            ) {
                Text(
                    text = stringResource(R.string.action_see_all),
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.primary
                )
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowLeft,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(18.dp)
                )
            }
        }

        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("home_row_${row.id}")
        ) {
            items(
                items = row.items,
                key = { "${row.id}_${it.detailKey}" }
            ) { item ->
                PosterCard(
                    item = item,
                    onClick = { onTitleClick(item) },
                    modifier = Modifier.width(126.dp)
                )
            }
        }
    }
}
