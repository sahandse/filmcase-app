package com.example.features.browse

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.Sort
import androidx.compose.material.icons.automirrored.rounded.ViewList
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.BookmarkBorder
import androidx.compose.material.icons.rounded.Casino
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.GridOn
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.KeyboardArrowUp
import androidx.compose.material.icons.rounded.LocalMovies
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.FloatingActionButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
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
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import coil.compose.SubcomposeAsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.model.Genre
import com.example.data.model.HomeRow
import com.example.data.model.MediaTitle
import com.example.ui.components.CardShape
import com.example.ui.components.DubSubBadgeRow
import com.example.ui.components.EmptyStateView
import com.example.ui.components.ErrorStateView
import com.example.ui.components.PosterCard
import com.example.ui.components.PosterFallbackPlaceholder
import com.example.ui.components.PosterGridSkeleton
import com.example.ui.components.TvFocusRestoreEffect
import com.example.ui.components.ShimmerBox
import com.example.ui.components.tvFocusBorder
import com.example.ui.components.tvMenuKeyAction
import com.example.ui.theme.ObsidianBlack
import com.example.ui.theme.RatingGold
import com.example.ui.viewmodel.AudioLanguageFilter
import com.example.ui.viewmodel.BrowseSortOption
import com.example.ui.viewmodel.BrowseViewMode
import com.example.ui.viewmodel.BrowseViewModel
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BrowseScreen(
    title: String,
    viewModel: BrowseViewModel,
    bookmarkedKeys: Set<String>,
    watchedKeys: Set<String> = emptySet(),
    isKidsMode: Boolean = false,
    onToggleBookmark: (MediaTitle) -> Unit,
    onTitleClick: (MediaTitle) -> Unit,
    modifier: Modifier = Modifier
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val visibleItems = remember(state.items, isKidsMode) {
        if (isKidsMode) state.items.filter { it.isKidsFriendly } else state.items
    }
    val gridState = rememberLazyGridState()
    val listState = rememberLazyListState()
    val scope = rememberCoroutineScope()
    val haptic = LocalHapticFeedback.current

    var showInlineSearch by remember { mutableStateOf(false) }
    var showSortSheet by remember { mutableStateOf(false) }
    var showFilterSheet by remember { mutableStateOf(false) }
    var quickPeekItem by remember { mutableStateOf<MediaTitle?>(null) }

    val openQuickPeek: (MediaTitle) -> Unit = { target ->
        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
        quickPeekItem = target
    }

    val isGridMode = state.viewMode != BrowseViewMode.LIST

    // Remember the last focused card so focus can be restored after back navigation.
    var lastFocusedKey by rememberSaveable { mutableStateOf<String?>(null) }

    val shouldLoadMoreGrid by remember {
        derivedStateOf {
            val info = gridState.layoutInfo
            val lastVisible = info.visibleItemsInfo.lastOrNull()?.index ?: 0
            val total = info.totalItemsCount
            total > 0 && lastVisible >= total - 6
        }
    }

    val shouldLoadMoreList by remember {
        derivedStateOf {
            val info = listState.layoutInfo
            val lastVisible = info.visibleItemsInfo.lastOrNull()?.index ?: 0
            val total = info.totalItemsCount
            total > 0 && lastVisible >= total - 4
        }
    }

    val showScrollToTop by remember(isGridMode) {
        derivedStateOf {
            if (isGridMode) {
                gridState.firstVisibleItemIndex >= 4
            } else {
                listState.firstVisibleItemIndex >= 4
            }
        }
    }

    LaunchedEffect(shouldLoadMoreGrid, shouldLoadMoreList, state.hasMore, state.isLoadingMore, isGridMode) {
        val trigger = if (isGridMode) shouldLoadMoreGrid else shouldLoadMoreList
        if (trigger && state.hasMore && !state.isLoadingMore) {
            viewModel.loadNextPage()
        }
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Column(modifier = Modifier.fillMaxSize()) {
            // Top Header with Quick Search, Random Pick, Sort, Advanced Filter, and 3-way View Mode
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(start = 16.dp, end = 6.dp, top = 12.dp, bottom = 6.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = title,
                    style = MaterialTheme.typography.headlineSmall,
                    color = MaterialTheme.colorScheme.onBackground,
                    fontWeight = FontWeight.Bold
                )

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(0.dp)
                ) {
                    IconButton(
                        onClick = {
                            showInlineSearch = !showInlineSearch
                            if (!showInlineSearch && state.inlineQuery.isNotEmpty()) {
                                viewModel.onInlineQueryChange("")
                            }
                        },
                        modifier = Modifier.testTag("browse_inline_search_toggle")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Search,
                            contentDescription = stringResource(R.string.nav_search),
                            tint = if (showInlineSearch || state.inlineQuery.isNotBlank()) {
                                MaterialTheme.colorScheme.primary
                            } else {
                                MaterialTheme.colorScheme.onSurfaceVariant
                            }
                        )
                    }

                    if (visibleItems.isNotEmpty()) {
                        IconButton(
                            onClick = {
                                haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                val topPool = visibleItems.filter { it.numericRating >= 7.0 }
                                    .ifEmpty { visibleItems }
                                onTitleClick(topPool.random())
                            },
                            modifier = Modifier.testTag("browse_random_pick_button")
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Casino,
                                contentDescription = stringResource(R.string.browse_random_pick),
                                tint = MaterialTheme.colorScheme.primary
                            )
                        }
                    }

                    IconButton(
                        onClick = { showSortSheet = true },
                        modifier = Modifier.testTag("browse_sort_button")
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Rounded.Sort,
                            contentDescription = stringResource(R.string.sort_title),
                            tint = if (state.sortOption != BrowseSortOption.DEFAULT) {
                                MaterialTheme.colorScheme.primary
                            } else {
                                MaterialTheme.colorScheme.onSurfaceVariant
                            }
                        )
                    }

                    IconButton(
                        onClick = { showFilterSheet = true },
                        modifier = Modifier.testTag("browse_filter_button")
                    ) {
                        BadgedBox(
                            badge = {
                                if (state.activeFilterCount > 0) {
                                    Badge(
                                        containerColor = MaterialTheme.colorScheme.primary,
                                        contentColor = MaterialTheme.colorScheme.onPrimary
                                    ) {
                                        Text("${state.activeFilterCount}")
                                    }
                                }
                            }
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Tune,
                                contentDescription = stringResource(R.string.filter_title),
                                tint = if (state.activeFilterCount > 0) {
                                    MaterialTheme.colorScheme.primary
                                } else {
                                    MaterialTheme.colorScheme.onSurfaceVariant
                                }
                            )
                        }
                    }

                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                            viewModel.toggleViewMode()
                        },
                        modifier = Modifier.testTag("browse_view_mode_button")
                    ) {
                        val (modeIcon, modeDesc) = when (state.viewMode) {
                            BrowseViewMode.GRID_3 -> Icons.Rounded.GridView to stringResource(R.string.browse_view_grid_2)
                            BrowseViewMode.GRID_2 -> Icons.AutoMirrored.Rounded.ViewList to stringResource(R.string.view_mode_list)
                            BrowseViewMode.LIST -> Icons.Rounded.GridOn to stringResource(R.string.browse_view_grid_3)
                        }
                        Icon(
                            imageVector = modeIcon,
                            contentDescription = modeDesc,
                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            // Collapsible In-Page Quick Search
            AnimatedVisibility(visible = showInlineSearch) {
                BrowseInlineSearchBar(
                    query = state.inlineQuery,
                    onQueryChange = { viewModel.onInlineQueryChange(it) },
                    onClose = {
                        viewModel.onInlineQueryChange("")
                        showInlineSearch = false
                    }
                )
            }

            // Smart Collections Shortcut Cards
            BrowseSmartCollectionsRow(
                selected = state.collectionPreset,
                onSelect = { viewModel.selectCollectionPreset(it) }
            )

            Spacer(Modifier.height(8.dp))

            // Quick Dubbed / Subtitled Filter Strip
            AudioQuickFilterRow(
                selected = state.audioFilter,
                onSelect = { viewModel.selectAudioFilter(it) }
            )

            Spacer(Modifier.height(8.dp))

            // Genre Filter Chips
            if (state.genres.isNotEmpty()) {
                GenreFilterBar(
                    genres = state.genres,
                    selectedGenre = state.selectedGenre,
                    onSelectGenre = { viewModel.selectGenre(it) }
                )
                Spacer(Modifier.height(6.dp))
            }

            // Dynamic Country Filter Strip (derived from real API items)
            if (state.availableCountries.isNotEmpty()) {
                BrowseCountryFilterRow(
                    countries = state.availableCountries,
                    selectedCountry = state.selectedCountry,
                    onSelectCountry = { viewModel.selectCountry(it) }
                )
                Spacer(Modifier.height(6.dp))
            }

            // Results Counter + Active Removable Filter Chips
            if (!state.isInitialLoading && (visibleItems.isNotEmpty() || state.hasAnyFilterOrQuery)) {
                BrowseActiveFiltersBar(
                    resultCount = visibleItems.size,
                    state = state,
                    onClearGenre = { viewModel.selectGenre(null) },
                    onClearAudio = { viewModel.selectAudioFilter(AudioLanguageFilter.ALL) },
                    onClearRating = { viewModel.clearMinRating() },
                    onClearYear = { viewModel.clearYearFilter() },
                    onClearCountry = { viewModel.selectCountry(null) },
                    onClearCollection = { viewModel.selectCollectionPreset(com.example.ui.viewmodel.BrowseCollectionPreset.NONE) },
                    onResetAll = {
                        showInlineSearch = false
                        viewModel.resetFilters()
                    }
                )
                Spacer(Modifier.height(4.dp))
            }

            // Content Area wrapped in Material 3 PullToRefreshBox
            PullToRefreshBox(
                isRefreshing = state.isRefreshing,
                onRefresh = { viewModel.refresh() },
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
            ) {
                BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
                    val columns = when (state.viewMode) {
                        BrowseViewMode.GRID_2 -> when {
                            maxWidth >= 1400.dp -> 5
                            maxWidth >= 840.dp -> 4
                            maxWidth >= 600.dp -> 3
                            else -> 2
                        }
                        else -> when {
                            maxWidth >= 1400.dp -> 6
                            maxWidth >= 840.dp -> 5
                            maxWidth >= 600.dp -> 4
                            else -> 3
                        }
                    }

                    when {
                        state.isInitialLoading -> {
                            PosterGridSkeleton(columns = columns, rows = 4)
                        }
                        state.errorMessage != null && visibleItems.isEmpty() -> {
                            ErrorStateView(
                                message = state.errorMessage!!,
                                onRetry = { viewModel.retry() }
                            )
                        }
                        visibleItems.isEmpty() -> {
                            val hasActiveFilters = state.hasAnyFilterOrQuery
                            EmptyStateView(
                                icon = Icons.Rounded.LocalMovies,
                                title = stringResource(R.string.browse_empty_title),
                                subtitle = if (isKidsMode) stringResource(R.string.kids_mode_empty_subtitle)
                                else stringResource(R.string.browse_empty_subtitle),
                                actionLabel = if (hasActiveFilters) {
                                    stringResource(R.string.filter_reset)
                                } else {
                                    stringResource(R.string.action_retry)
                                },
                                onAction = {
                                    if (hasActiveFilters) {
                                        showInlineSearch = false
                                        viewModel.resetFilters()
                                    } else {
                                        viewModel.retry()
                                    }
                                }
                            )
                        }
                        isGridMode -> {
                            val showSpotlight = visibleItems.size > 1 && state.inlineQuery.isBlank()
                            val spotlight = if (showSpotlight) visibleItems.firstOrNull() else null
                            val restItems = if (spotlight != null) visibleItems.drop(1) else visibleItems
                            val isLargeGrid = state.viewMode == BrowseViewMode.GRID_2

                            LazyVerticalGrid(
                                state = gridState,
                                columns = GridCells.Fixed(columns),
                                contentPadding = PaddingValues(
                                    start = 16.dp,
                                    end = 16.dp,
                                    top = 8.dp,
                                    bottom = 84.dp
                                ),
                                horizontalArrangement = Arrangement.spacedBy(if (isLargeGrid) 14.dp else 12.dp),
                                verticalArrangement = Arrangement.spacedBy(18.dp),
                                modifier = Modifier
                                    .fillMaxSize()
                                    .testTag("browse_poster_grid")
                            ) {
                                if (spotlight != null) {
                                    item(
                                        key = "spotlight_${spotlight.detailKey}",
                                        span = { GridItemSpan(columns) }
                                    ) {
                                        CategorySpotlightCard(
                                            item = spotlight,
                                            onClick = { onTitleClick(spotlight) },
                                            onLongClick = { openQuickPeek(spotlight) }
                                        )
                                    }
                                }

                                items(
                                    items = restItems,
                                    key = { it.detailKey }
                                ) { item ->
                                    val fr = remember { FocusRequester() }
                                    TvFocusRestoreEffect(
                                        lastFocusedKey = lastFocusedKey,
                                        itemKey = item.detailKey,
                                        focusRequester = fr
                                    )
                                    PosterCard(
                                        item = item,
                                        onClick = { onTitleClick(item) },
                                        onLongClick = { openQuickPeek(item) },
                                        showSubtitleMeta = isLargeGrid,
                                        isBookmarked = item.detailKey in bookmarkedKeys,
                                        isWatched = item.detailKey in watchedKeys,
                                        onToggleBookmark = { onToggleBookmark(item) },
                                        focusRequester = fr,
                                        onFocusChangedCallback = { focused -> if (focused) lastFocusedKey = item.detailKey }
                                    )
                                }

                                if (state.isLoadingMore) {
                                    item(span = { GridItemSpan(columns) }) {
                                        LoadingMoreIndicator()
                                    }
                                }
                            }
                        }
                        else -> {
                            val showSpotlight = visibleItems.size > 1 && state.inlineQuery.isBlank()
                            val spotlight = if (showSpotlight) visibleItems.firstOrNull() else null
                            val restItems = if (spotlight != null) visibleItems.drop(1) else visibleItems

                            LazyColumn(
                                state = listState,
                                contentPadding = PaddingValues(
                                    start = 16.dp,
                                    end = 16.dp,
                                    top = 8.dp,
                                    bottom = 84.dp
                                ),
                                verticalArrangement = Arrangement.spacedBy(12.dp),
                                modifier = Modifier
                                    .fillMaxSize()
                                    .testTag("browse_poster_list")
                            ) {
                                if (spotlight != null) {
                                    item(key = "spotlight_list_${spotlight.detailKey}") {
                                        CategorySpotlightCard(
                                            item = spotlight,
                                            onClick = { onTitleClick(spotlight) },
                                            onLongClick = { openQuickPeek(spotlight) }
                                        )
                                    }
                                }

                                items(
                                    items = restItems,
                                    key = { it.detailKey }
                                ) { item ->
                                    BrowseDetailedListCard(
                                        item = item,
                                        isBookmarked = item.detailKey in bookmarkedKeys,
                                        isWatched = item.detailKey in watchedKeys,
                                        onToggleBookmark = { onToggleBookmark(item) },
                                        onClick = { onTitleClick(item) },
                                        onLongClick = { openQuickPeek(item) }
                                    )
                                }

                                if (state.isLoadingMore) {
                                    item { LoadingMoreIndicator() }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Scroll-to-Top Floating Button
        AnimatedVisibility(
            visible = showScrollToTop,
            enter = fadeIn() + scaleIn(),
            exit = fadeOut() + scaleOut(),
            modifier = Modifier
                .align(Alignment.BottomEnd)
                .padding(18.dp)
        ) {
            FloatingActionButton(
                onClick = {
                    scope.launch {
                        if (isGridMode) {
                            gridState.animateScrollToItem(0)
                        } else {
                            listState.animateScrollToItem(0)
                        }
                    }
                },
                shape = CircleShape,
                containerColor = MaterialTheme.colorScheme.surface,
                contentColor = MaterialTheme.colorScheme.primary,
                elevation = FloatingActionButtonDefaults.elevation(defaultElevation = 2.dp),
                modifier = Modifier
                    .size(48.dp)
                    .border(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.6f), CircleShape)
                    .testTag("scroll_to_top_button")
            ) {
                Icon(
                    imageVector = Icons.Rounded.KeyboardArrowUp,
                    contentDescription = stringResource(R.string.scroll_to_top)
                )
            }
        }
    }

    if (showSortSheet) {
        SortBottomSheet(
            selected = state.sortOption,
            onSelect = { viewModel.selectSort(it) },
            onDismiss = { showSortSheet = false }
        )
    }

    if (showFilterSheet) {
        AdvancedFilterBottomSheet(
            initialAudio = state.audioFilter,
            initialMinRating = state.minRating,
            initialYear = state.yearFilter,
            onApply = { audio, rating, year ->
                viewModel.applyAdvancedFilters(audio, rating, year)
            },
            onReset = { viewModel.resetFilters() },
            onDismiss = { showFilterSheet = false }
        )
    }

    quickPeekItem?.let { item ->
        QuickPeekBottomSheet(
            item = item,
            isBookmarked = item.detailKey in bookmarkedKeys,
            onToggleBookmark = { onToggleBookmark(item) },
            onOpenDetail = { onTitleClick(item) },
            onDismiss = { quickPeekItem = null }
        )
    }
}

@Composable
private fun AudioQuickFilterRow(
    selected: AudioLanguageFilter,
    onSelect: (AudioLanguageFilter) -> Unit
) {
    val options = listOf(
        AudioLanguageFilter.ALL to stringResource(R.string.audio_filter_all),
        AudioLanguageFilter.DUBBED to stringResource(R.string.audio_filter_dubbed),
        AudioLanguageFilter.SUBTITLED to stringResource(R.string.audio_filter_subtitled)
    )
    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("audio_filter_row")
    ) {
        items(options, key = { it.first.name }) { (filter, label) ->
            val isSelected = selected == filter
            Surface(
                onClick = { onSelect(filter) },
                shape = RoundedCornerShape(10.dp),
                color = if (isSelected) MaterialTheme.colorScheme.primaryContainer
                else MaterialTheme.colorScheme.surface,
                border = BorderStroke(
                    1.dp,
                    if (isSelected) MaterialTheme.colorScheme.primary
                    else MaterialTheme.colorScheme.outlineVariant
                ),
                modifier = Modifier
                    .height(36.dp)
                    .testTag("audio_chip_${filter.name.lowercase()}")
            ) {
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier.padding(horizontal = 12.dp)
                ) {
                    Text(
                        text = label,
                        style = MaterialTheme.typography.labelMedium,
                        color = if (isSelected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.onSurfaceVariant,
                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun CategorySpotlightCard(
    item: MediaTitle,
    onClick: () -> Unit,
    onLongClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(176.dp)
            .tvFocusBorder(CardShape)
            .tvMenuKeyAction(onLongClick)
            .clip(CardShape)
            .background(MaterialTheme.colorScheme.surface)
            .border(1.dp, MaterialTheme.colorScheme.outlineVariant, CardShape)
            .combinedClickable(onClick = onClick, onLongClick = onLongClick)
            .testTag("browse_spotlight_card")
    ) {
        SubcomposeAsyncImage(
            model = ImageRequest.Builder(LocalContext.current)
                .data(item.bestBannerImage)
                .crossfade(true)
                .build(),
            contentDescription = item.displayTitle,
            contentScale = ContentScale.Crop,
            modifier = Modifier.fillMaxSize(),
            loading = { ShimmerBox(modifier = Modifier.fillMaxSize()) },
            error = { PosterFallbackPlaceholder() }
        )

        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        0.0f to ObsidianBlack.copy(alpha = 0.25f),
                        0.5f to ObsidianBlack.copy(alpha = 0.45f),
                        1.0f to ObsidianBlack.copy(alpha = 0.94f)
                    )
                )
        )

        // Top badge
        Row(
            modifier = Modifier
                .align(Alignment.TopStart)
                .fillMaxWidth()
                .padding(12.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Surface(
                color = MaterialTheme.colorScheme.primary.copy(alpha = 0.92f),
                shape = RoundedCornerShape(8.dp)
            ) {
                Text(
                    text = stringResource(R.string.spotlight_label),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onPrimary,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp)
                )
            }

            DubSubBadgeRow(
                isDubbed = item.effectiveHasDubbed,
                hasSubtitle = item.effectiveHasSubtitle,
                compact = true
            )
        }

        // Bottom info + play CTA
        Row(
            modifier = Modifier
                .align(Alignment.BottomStart)
                .fillMaxWidth()
                .padding(14.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Bottom
        ) {
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = item.displayTitle,
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onBackground,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Row(
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    if (!item.rating.isNullOrBlank()) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Star,
                                contentDescription = null,
                                tint = RatingGold,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = item.rating,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onBackground
                            )
                        }
                    }
                    if (!item.year.isNullOrBlank()) {
                        Text(
                            text = item.year,
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    if (item.genres.isNotEmpty()) {
                        Text(
                            text = item.genres.take(2).joinToString(" • "),
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }

            Spacer(Modifier.width(10.dp))

            Surface(
                color = MaterialTheme.colorScheme.primary,
                shape = CircleShape,
                modifier = Modifier.size(40.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Rounded.PlayArrow,
                        contentDescription = stringResource(R.string.action_play),
                        tint = MaterialTheme.colorScheme.onPrimary,
                        modifier = Modifier.size(22.dp)
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun BrowseDetailedListCard(
    item: MediaTitle,
    isBookmarked: Boolean,
    isWatched: Boolean,
    onToggleBookmark: () -> Unit,
    onClick: () -> Unit,
    onLongClick: () -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .fillMaxWidth()
            .tvFocusBorder(CardShape)
            .tvMenuKeyAction(onLongClick)
            .clip(CardShape)
            .combinedClickable(onClick = onClick, onLongClick = onLongClick)
            .testTag("browse_list_card_${item.detailKey}")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(12.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.Top
        ) {
            Box(
                modifier = Modifier
                    .width(78.dp)
                    .aspectRatio(2f / 3f)
                    .clip(RoundedCornerShape(10.dp))
                    .background(MaterialTheme.colorScheme.background)
                    .border(1.dp, MaterialTheme.colorScheme.outlineVariant, RoundedCornerShape(10.dp))
            ) {
                SubcomposeAsyncImage(
                    model = ImageRequest.Builder(LocalContext.current)
                        .data(item.bestPosterImage)
                        .crossfade(true)
                        .build(),
                    contentDescription = item.displayTitle,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize(),
                    error = { PosterFallbackPlaceholder() }
                )
                if (isWatched) {
                    Icon(
                        imageVector = Icons.Rounded.CheckCircle,
                        contentDescription = stringResource(R.string.badge_watched),
                        tint = Color(0xFF34D399),
                        modifier = Modifier
                            .align(Alignment.TopEnd)
                            .padding(4.dp)
                            .size(18.dp)
                    )
                }
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = item.displayTitle,
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurface,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f)
                    )
                    IconButton(
                        onClick = onToggleBookmark,
                        modifier = Modifier.size(32.dp)
                    ) {
                        Icon(
                            imageVector = if (isBookmarked) Icons.Rounded.Bookmark else Icons.Rounded.BookmarkBorder,
                            contentDescription = stringResource(R.string.action_bookmark),
                            tint = if (isBookmarked) MaterialTheme.colorScheme.primary
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }

                if (!item.secondaryTitle.isNullOrBlank()) {
                    Text(
                        text = item.secondaryTitle!!,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }

                Row(
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    if (!item.rating.isNullOrBlank()) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Star,
                                contentDescription = null,
                                tint = RatingGold,
                                modifier = Modifier.size(14.dp)
                            )
                            Text(
                                text = item.rating,
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                    }
                    if (!item.year.isNullOrBlank()) {
                        Text(
                            text = item.year,
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    DubSubBadgeRow(
                        isDubbed = item.effectiveHasDubbed,
                        hasSubtitle = item.effectiveHasSubtitle,
                        compact = true
                    )
                }

                if (item.genres.isNotEmpty()) {
                    Text(
                        text = item.genres.take(3).joinToString(" • "),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.primary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }

                if (!item.summary.isNullOrBlank()) {
                    Text(
                        text = item.summary,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }
    }
}

@Composable
private fun LoadingMoreIndicator() {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 18.dp),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically
    ) {
        CircularProgressIndicator(
            modifier = Modifier.size(20.dp),
            strokeWidth = 2.dp,
            color = MaterialTheme.colorScheme.primary
        )
        Spacer(Modifier.width(10.dp))
        Text(
            text = stringResource(R.string.loading_more),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

@Composable
private fun GenreFilterBar(
    genres: List<Genre>,
    selectedGenre: Genre?,
    onSelectGenre: (Genre?) -> Unit
) {
    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("genre_chips_row")
    ) {
        item(key = "genre_all") {
            GenreChip(
                label = stringResource(R.string.genre_all),
                selected = selectedGenre == null,
                onClick = { onSelectGenre(null) },
                testTag = "genre_chip_all"
            )
        }
        items(items = genres, key = { it.id }) { genre ->
            GenreChip(
                label = genre.name,
                selected = selectedGenre?.id == genre.id,
                onClick = { onSelectGenre(genre) },
                testTag = "genre_chip_${genre.id}"
            )
        }
    }
}

@Composable
private fun GenreChip(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String
) {
    Surface(
        onClick = onClick,
        shape = RoundedCornerShape(12.dp),
        color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surface,
        border = if (selected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .height(38.dp)
            .testTag(testTag)
    ) {
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.padding(horizontal = 14.dp)
        ) {
            Text(
                text = label,
                style = MaterialTheme.typography.labelMedium,
                color = if (selected) MaterialTheme.colorScheme.onPrimary
                else MaterialTheme.colorScheme.onSurface,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
            )
        }
    }
}

@Composable
fun SeeAllScreen(
    row: HomeRow?,
    onBack: () -> Unit,
    onTitleClick: (MediaTitle) -> Unit
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .safeDrawingPadding()
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            IconButton(
                onClick = onBack,
                modifier = Modifier.testTag("see_all_back_button")
            ) {
                Icon(
                    imageVector = Icons.AutoMirrored.Rounded.ArrowBack,
                    contentDescription = stringResource(R.string.action_back),
                    tint = MaterialTheme.colorScheme.onBackground
                )
            }
            Text(
                text = row?.title ?: stringResource(R.string.action_see_all),
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onBackground,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.weight(1f)
            )
        }

        val itemsList = row?.items.orEmpty()
        if (itemsList.isEmpty()) {
            EmptyStateView(
                icon = Icons.Rounded.LocalMovies,
                title = stringResource(R.string.browse_empty_title),
                subtitle = stringResource(R.string.browse_empty_subtitle)
            )
        } else {
            BoxWithConstraints(modifier = Modifier.weight(1f).fillMaxWidth()) {
                val columns = when {
                    maxWidth >= 1400.dp -> 6
                    maxWidth >= 840.dp -> 5
                    maxWidth >= 600.dp -> 4
                    else -> 3
                }
                LazyVerticalGrid(
                    columns = GridCells.Fixed(columns),
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalArrangement = Arrangement.spacedBy(18.dp),
                    modifier = Modifier
                        .fillMaxSize()
                        .testTag("see_all_grid")
                ) {
                    items(items = itemsList, key = { it.detailKey }) { item ->
                        PosterCard(
                            item = item,
                            onClick = { onTitleClick(item) },
                            showSubtitleMeta = false
                        )
                    }
                }
            }
        }
    }
}
