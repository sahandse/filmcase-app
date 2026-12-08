package com.example.features.home

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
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
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.BookmarkBorder
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.MovieFilter
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.Alignment
import androidx.compose.ui.focus.onFocusChanged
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
import coil.ImageLoader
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
import com.example.ui.components.LocalTvMode
import com.example.ui.components.tvFocusBorder
import com.example.ui.components.PosterCard
import com.example.ui.components.TvFocusRestoreEffect
import com.example.ui.components.PosterFallbackPlaceholder
import com.example.ui.components.ShimmerBox
import com.example.ui.components.rememberSecretTapTrigger
import com.example.ui.theme.ObsidianBlack
import com.example.ui.theme.RatingGold
import com.example.ui.viewmodel.HomeViewModel
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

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
    val secretTap = rememberSecretTapTrigger(onTriggered = onOpenDebug)

    // Prefetch poster images for the home feed to improve perceived scroll performance.
    val context = LocalContext.current
    LaunchedEffect(uiState) {
        val state = uiState as? UiState.Success<HomeFeed> ?: return@LaunchedEffect
        val feed = state.data
        val urls = (feed.banners + feed.rows.flatMap { it.items })
            .mapNotNull { it.bestPosterImage ?: it.bestBannerImage }
            .distinct()
            .take(24)
        val loader = coil.ImageLoader(context)
        urls.forEach { url ->
            runCatching {
                loader.enqueue(
                    coil.request.ImageRequest.Builder(context)
                        .data(url)
                        .build()
                )
            }
        }
    }
    val listState = rememberLazyListState()
    val isScrolled by remember {
        derivedStateOf {
            listState.firstVisibleItemIndex > 0 || listState.firstVisibleItemScrollOffset > 72
        }
    }
    val hasHeroOverlay = uiState is UiState.Success &&
        (uiState as UiState.Success<HomeFeed>).data.banners.isNotEmpty()
    val headerBgColor by animateColorAsState(
        targetValue = if (!hasHeroOverlay || isScrolled) {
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
        val heroHeight = if (isCompactPortrait) {
            (maxHeight * 0.85f).coerceIn(580.dp, 760.dp)
        } else {
            (maxHeight * 0.78f).coerceIn(520.dp, 680.dp)
        }

        when (val state = uiState) {
            is UiState.Loading -> Column(
                modifier = Modifier
                    .fillMaxSize()
                    .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                    .padding(top = 68.dp)
            ) {
                HomeFeedSkeleton()
            }
            is UiState.Error -> Box(
                modifier = Modifier
                    .fillMaxSize()
                    .then(if (applyHeaderStatusBarPadding) Modifier.statusBarsPadding() else Modifier)
                    .padding(top = 68.dp)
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
                    .padding(top = 68.dp)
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

        // Floating Translucent Header over the Full-Bleed Hero Slider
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
    // Remember the last focused card so focus can be restored after back navigation.
    var lastFocusedKey by rememberSaveable { mutableStateOf<String?>(null) }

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
                Spacer(Modifier.statusBarsPadding().height(68.dp))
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
                    onRemoveClick = onRemoveContinueWatching,
                    lastFocusedKey = lastFocusedKey,
                    onFocusedKeyChange = { lastFocusedKey = it }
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
                val forYouTitle = stringResource(R.string.home_for_you_title)
                HomeRowSection(
                    row = HomeRow(
                        id = "for_you_taste",
                        title = forYouTitle,
                        items = personalizedRecommendations
                    ),
                    onTitleClick = onTitleClick,
                    onSeeAllClick = {
                        onSeeAllClick(
                            HomeRow(
                                id = "for_you_taste",
                                title = forYouTitle,
                                items = personalizedRecommendations
                            )
                        )
                    },
                    lastFocusedKey = lastFocusedKey,
                    onFocusedKeyChange = { lastFocusedKey = it }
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
                    onSeeAllClick = onOpenWatchlist,
                    lastFocusedKey = lastFocusedKey,
                    onFocusedKeyChange = { lastFocusedKey = it }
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
                    onSeeAllClick = { onSeeAllClick(row) },
                    lastFocusedKey = lastFocusedKey,
                    onFocusedKeyChange = { lastFocusedKey = it }
                )
            }
        }
    }
}

@Composable
private fun ContinueWatchingSection(
    entries: List<WatchProgressEntry>,
    onResumeClick: (WatchProgressEntry) -> Unit,
    onRemoveClick: (String) -> Unit,
    lastFocusedKey: String?,
    onFocusedKeyChange: (String?) -> Unit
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
            // Vertical padding gives the TV focus lift room inside the clipped row.
            contentPadding = PaddingValues(
                horizontal = 16.dp,
                vertical = if (LocalTvMode.current) 10.dp else 0.dp
            ),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("continue_watching_list")
        ) {
            items(items = entries, key = { it.titleKey }) { entry ->
                val fr = remember { FocusRequester() }
                TvFocusRestoreEffect(
                    lastFocusedKey = lastFocusedKey,
                    itemKey = entry.titleKey,
                    focusRequester = fr
                )
                ContinueWatchingCard(
                    entry = entry,
                    onClick = { onResumeClick(entry) },
                    onRemove = { onRemoveClick(entry.titleKey) },
                    focusRequester = fr,
                    onFocusChangedCallback = { focused -> if (focused) onFocusedKeyChange(entry.titleKey) }
                )
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun ContinueWatchingCard(
    entry: WatchProgressEntry,
    onClick: () -> Unit,
    onRemove: () -> Unit,
    focusRequester: androidx.compose.ui.focus.FocusRequester? = null,
    onFocusChangedCallback: ((Boolean) -> Unit)? = null
) {
    val scope = rememberCoroutineScope()
    val bringIntoViewRequester = remember { BringIntoViewRequester() }
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .width(if (LocalTvMode.current) 340.dp else 214.dp)
            .bringIntoViewRequester(bringIntoViewRequester)
            .tvFocusBorder(CardShape)
            .clip(CardShape)
            .then(if (focusRequester != null) Modifier.focusRequester(focusRequester) else Modifier)
            .onFocusChanged { state ->
                onFocusChangedCallback?.invoke(state.isFocused)
                if (state.isFocused) scope.launch { runCatching { bringIntoViewRequester.bringIntoView() } }
            }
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
            .tvFocusBorder(RoundedCornerShape(0.dp))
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
    onSeeAllClick: () -> Unit,
    lastFocusedKey: String? = null,
    onFocusedKeyChange: (String?) -> Unit = {}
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
                style = if (LocalTvMode.current) MaterialTheme.typography.titleLarge
                else MaterialTheme.typography.titleMedium,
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
            // Vertical padding gives the TV focus lift room inside the clipped row.
            contentPadding = PaddingValues(
                horizontal = 16.dp,
                vertical = if (LocalTvMode.current) 10.dp else 0.dp
            ),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("home_row_${row.id}")
        ) {
            items(
                items = row.items,
                key = { "${row.id}_${it.detailKey}" }
            ) { item ->
                val posterWidth = if (LocalTvMode.current) 210.dp else 126.dp
                val fr = remember { FocusRequester() }
                TvFocusRestoreEffect(
                    lastFocusedKey = lastFocusedKey,
                    itemKey = item.detailKey,
                    focusRequester = fr
                )
                PosterCard(
                    item = item,
                    onClick = { onTitleClick(item) },
                    modifier = Modifier.width(posterWidth),
                    focusRequester = fr,
                    onFocusChangedCallback = { focused -> if (focused) onFocusedKeyChange(item.detailKey) }
                )
            }
        }
    }
}
