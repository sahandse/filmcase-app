package com.example.features.detail

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.OpenInNew
import androidx.compose.material.icons.rounded.Bookmark
import androidx.compose.material.icons.rounded.BookmarkBorder
import androidx.compose.material.icons.rounded.ClosedCaption
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Schedule
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Theaters
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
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
import com.example.core.ApiConstants
import com.example.data.model.EpisodeItem
import com.example.data.download.bestDownloadableStream
import com.example.data.model.MediaTitle
import com.example.data.model.PlaybackPayload
import com.example.data.model.StreamSource
import com.example.data.model.UserTitleReview
import com.example.data.model.WatchProgressEntry
import com.example.ui.components.CardShape
import com.example.ui.components.LocalTvMode
import com.example.ui.components.DubSubBadgeRow
import com.example.ui.components.EmptyStateView
import com.example.ui.components.PosterFallbackPlaceholder
import com.example.ui.components.ShimmerBox
import com.example.ui.components.tvFocusBorder
import com.example.ui.theme.ObsidianBlack
import com.example.ui.theme.RatingGold
import com.example.data.library.UserLibraryRepository
import com.example.ui.viewmodel.DetailViewModel
import kotlinx.coroutines.launch

@Composable
fun DetailScreen(
    viewModel: DetailViewModel,
    isBookmarked: Boolean,
    savedProgress: WatchProgressEntry?,
    watchedKeys: Set<String>,
    episodeProgress: Map<String, Float>,
    userReview: UserTitleReview? = null,
    cachedCatalog: List<MediaTitle> = emptyList(),
    onSaveReview: (rating: Int, note: String) -> Unit = { _, _ -> },
    onClearReview: () -> Unit = {},
    onToggleBookmark: (MediaTitle) -> Unit,
    onRelatedTitleClick: (MediaTitle) -> Unit,
    onBack: () -> Unit,
    onPlay: (PlaybackPayload) -> Unit,
    onDownload: (
        title: String,
        subtitle: String?,
        posterUrl: String?,
        qualityLabel: String,
        audioTag: String?,
        url: String,
        subtitleUrl: String?,
        onResult: (Boolean) -> Unit
    ) -> Unit
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val context = LocalContext.current
    val haptic = LocalHapticFeedback.current

    val noStreamMsg = stringResource(R.string.detail_no_stream_available)
    val noDownloadMsg = stringResource(R.string.download_no_links)
    val downloadStartedMsg = stringResource(R.string.download_started)
    val downloadFallbackMsg = stringResource(R.string.download_fallback_mp4)
    val bookmarkAddedMsg = stringResource(R.string.bookmark_added)
    val bookmarkRemovedMsg = stringResource(R.string.bookmark_removed)
    val externalPlayerError = stringResource(R.string.external_player_not_found)
    val reviewSavedMsg = stringResource(R.string.detail_review_saved_toast)

    var downloadTarget by remember { mutableStateOf<DownloadTarget?>(null) }
    var selectedTab by remember { mutableStateOf(DetailSectionTab.OVERVIEW) }
    var selectedAudioVersion by remember { mutableStateOf(AudioVersionFilter.ALL) }
    var activeTagSheet by remember { mutableStateOf<Pair<String, List<MediaTitle>>?>(null) }

    fun shareTitle(item: MediaTitle) {
        val shareUrl = item.slug?.takeIf { it.isNotBlank() }?.let { "${ApiConstants.BASE_HOST}/titles/$it" }
            ?: "${ApiConstants.BASE_HOST}/titles/${item.id}"
        val text = buildString {
            append(item.displayTitle)
            if (!item.year.isNullOrBlank()) append(" (${item.year})")
            append("\n")
            append(shareUrl)
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        runCatching {
            context.startActivity(Intent.createChooser(intent, item.displayTitle))
        }
    }

    fun openExternalPlayer(streamUrl: String, title: String) {
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(Uri.parse(streamUrl), "video/*")
            putExtra("title", title)
        }
        val opened = runCatching {
            context.startActivity(Intent.createChooser(intent, title))
            true
        }.getOrDefault(false)
        if (!opened) {
            scope.launch { snackbarHostState.showSnackbar(externalPlayerError) }
        }
    }

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
        snackbarHost = {
            SnackbarHost(
                hostState = snackbarHostState,
                modifier = Modifier.navigationBarsPadding()
            )
        }
    ) { innerPadding ->
        val item = state.title
        if (item == null) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
            ) {
                EmptyStateView(
                    icon = Icons.Rounded.Movie,
                    title = stringResource(R.string.browse_empty_title),
                    subtitle = stringResource(R.string.browse_empty_subtitle),
                    actionLabel = stringResource(R.string.action_back),
                    onAction = onBack
                )
            }
            return@Scaffold
        }

        val activeSeason = item.seasons.getOrNull(state.selectedSeasonIndex)
        val primaryPayload = remember(item, savedProgress, selectedAudioVersion) {
            resolvePrimaryPlayback(item, savedProgress?.positionMs ?: 0L, selectedAudioVersion)
        }
        val dubbedPayload = remember(item, savedProgress) {
            resolvePrimaryPlayback(item, savedProgress?.positionMs ?: 0L, AudioVersionFilter.DUBBED, strictVersion = true)
        }
        val subtitledPayload = remember(item, savedProgress) {
            resolvePrimaryPlayback(item, savedProgress?.positionMs ?: 0L, AudioVersionFilter.SUBTITLED, strictVersion = true)
        }

        Box(modifier = Modifier.fillMaxSize()) {
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .navigationBarsPadding()
                    .testTag("detail_scroll_list"),
                contentPadding = PaddingValues(bottom = 132.dp)
            ) {
                // Hero backdrop with title / rating / synopsis overlaid, plus Back, Bookmark, Share
                item(key = "hero_header") {
                    DetailHeroHeader(
                        item = item,
                        isBookmarked = isBookmarked,
                        onBack = onBack,
                        onBookmarkClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            val willAdd = !isBookmarked
                            onToggleBookmark(item)
                            scope.launch {
                                snackbarHostState.showSnackbar(if (willAdd) bookmarkAddedMsg else bookmarkRemovedMsg)
                            }
                        },
                        onShareClick = { shareTitle(item) },
                        onGenreClick = { genreName ->
                            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                            val matches = cachedCatalog.filter { candidate ->
                                candidate.detailKey != item.detailKey &&
                                    candidate.genres.any {
                                        it.equals(genreName, ignoreCase = true) ||
                                            it.contains(genreName, ignoreCase = true)
                                    }
                            }
                            activeTagSheet = genreName to matches
                        }
                    )
                }

                // Dual audio shortcuts, saved progress, quick specs and detail tabs
                item(key = "meta_and_actions") {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp),
                        verticalArrangement = Arrangement.spacedBy(16.dp)
                    ) {
                        // Audio version shortcuts + saved progress
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            // Quick Play Dubbed vs Play Subtitled buttons when a single movie or series has BOTH versions
                            if (dubbedPayload != null && subtitledPayload != null) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .testTag("detail_dual_version_quick_play"),
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Surface(
                                        onClick = {
                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                            selectedAudioVersion = AudioVersionFilter.DUBBED
                                            onPlay(dubbedPayload)
                                        },
                                        color = MaterialTheme.colorScheme.primary.copy(alpha = 0.14f),
                                        shape = RoundedCornerShape(12.dp),
                                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.5f)),
                                        modifier = Modifier
                                            .weight(1f)
                                            .height(44.dp)
                                            .testTag("detail_quick_play_dubbed")
                                    ) {
                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
                                            modifier = Modifier.padding(horizontal = 10.dp)
                                        ) {
                                            Icon(
                                                imageVector = Icons.Rounded.Mic,
                                                contentDescription = null,
                                                tint = MaterialTheme.colorScheme.primary,
                                                modifier = Modifier.size(17.dp)
                                            )
                                            Text(
                                                text = stringResource(R.string.detail_play_dubbed),
                                                style = MaterialTheme.typography.labelLarge,
                                                color = MaterialTheme.colorScheme.primary,
                                                fontWeight = FontWeight.Bold
                                            )
                                        }
                                    }
                                    Surface(
                                        onClick = {
                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                            selectedAudioVersion = AudioVersionFilter.SUBTITLED
                                            onPlay(subtitledPayload)
                                        },
                                        color = SubtitledSkyBlue.copy(alpha = 0.14f),
                                        shape = RoundedCornerShape(12.dp),
                                        border = BorderStroke(1.dp, SubtitledSkyBlue.copy(alpha = 0.5f)),
                                        modifier = Modifier
                                            .weight(1f)
                                            .height(44.dp)
                                            .testTag("detail_quick_play_subtitled")
                                    ) {
                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
                                            modifier = Modifier.padding(horizontal = 10.dp)
                                        ) {
                                            Icon(
                                                imageVector = Icons.Rounded.ClosedCaption,
                                                contentDescription = null,
                                                tint = SubtitledSkyBlue,
                                                modifier = Modifier.size(17.dp)
                                            )
                                            Text(
                                                text = stringResource(R.string.detail_play_subtitled),
                                                style = MaterialTheme.typography.labelLarge,
                                                color = SubtitledSkyBlue,
                                                fontWeight = FontWeight.Bold
                                            )
                                        }
                                    }
                                }
                            }

                            if (savedProgress != null && savedProgress.durationMs > 0L) {
                                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                    LinearProgressIndicator(
                                        progress = { savedProgress.progressFraction },
                                        color = MaterialTheme.colorScheme.primary,
                                        trackColor = MaterialTheme.colorScheme.surfaceVariant,
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .height(4.dp)
                                            .clip(RoundedCornerShape(4.dp))
                                    )
                                    if (savedProgress.remainingMinutes > 0) {
                                        Text(
                                            text = "${savedProgress.remainingMinutes} دقیقه باقی‌مانده",
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                }
                            }
                        }

                        if (state.isEnriching) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                CircularProgressIndicator(
                                    modifier = Modifier.size(16.dp),
                                    strokeWidth = 2.dp,
                                    color = MaterialTheme.colorScheme.primary
                                )
                                Text(
                                    text = stringResource(R.string.detail_loading_extra),
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }

                        // Quick Specs Card Grid (Duration, Country, Qualities, Dub/Sub)
                        DetailQuickSpecsGrid(item = item)

                        // Filimo-style Segmented Detail Tabs
                        DetailSectionTabBar(
                            selected = selectedTab,
                            onSelect = { selectedTab = it }
                        )
                    }
                }

                // TAB 1: Overview, Synopsis, Clickable Cast & Personal Local Review
                if (selectedTab == DetailSectionTab.OVERVIEW) {
                    if (item.cast.isNotEmpty()) {
                        item(key = "cast_section") {
                            CastRailSection(
                                cast = item.cast,
                                onPersonClick = { person ->
                                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                    val needle = person.name.trim()
                                    val matches = cachedCatalog.filter { candidate ->
                                        candidate.detailKey != item.detailKey && (
                                            candidate.cast.any { it.name.contains(needle, ignoreCase = true) } ||
                                                candidate.summary?.contains(needle, ignoreCase = true) == true
                                        )
                                    }
                                    activeTagSheet = person.name to matches
                                }
                            )
                        }
                    }

                    item(key = "personal_review_section") {
                        Spacer(Modifier.height(20.dp))
                        PersonalReviewCard(
                            review = userReview,
                            onSave = { rating, note ->
                                onSaveReview(rating, note)
                                scope.launch { snackbarHostState.showSnackbar(reviewSavedMsg) }
                            },
                            onClear = onClearReview
                        )
                    }
                }

                // TAB 2: Direct Stream Qualities Comparison + Series Seasons & Episodes
                if (selectedTab == DetailSectionTab.LINKS) {
                    if (item.streams.isNotEmpty() || item.subtitles.isNotEmpty()) {
                        item(key = "direct_links_section") {
                            DetailLinksComparisonSection(
                                item = item,
                                selectedVersion = selectedAudioVersion,
                                onSelectVersion = { selectedAudioVersion = it },
                                onPlayStream = { streamIndex ->
                                    onPlay(
                                        PlaybackPayload(
                                            titleKey = item.detailKey,
                                            title = item.displayTitle,
                                            subtitle = item.secondaryTitle,
                                            posterUrl = item.bestPosterImage,
                                            backdropUrl = item.bestBannerImage,
                                            streams = item.streams,
                                            subtitles = item.subtitles,
                                            initialStreamIndex = streamIndex,
                                            resumePositionMs = savedProgress?.positionMs ?: 0L
                                        )
                                    )
                                },
                                onDownloadStream = { stream ->
                                    val downloadStream = bestDownloadableStream(stream, item.streams)
                                    if (downloadStream == null) {
                                        scope.launch { snackbarHostState.showSnackbar(noDownloadMsg) }
                                    } else {
                                        onDownload(
                                            item.displayTitle,
                                            item.secondaryTitle,
                                            item.bestPosterImage,
                                            downloadStream.label,
                                            downloadStream.effectiveAudioTag,
                                            downloadStream.url,
                                            item.subtitles.firstOrNull()?.url
                                        ) { ok ->
                                            scope.launch {
                                                snackbarHostState.showSnackbar(
                                                    when {
                                                        !ok -> noDownloadMsg
                                                        downloadStream.url != stream.url -> downloadFallbackMsg
                                                        else -> downloadStartedMsg
                                                    }
                                                )
                                            }
                                        }
                                    }
                                },
                                onDownloadSubtitle = { sub ->
                                    onDownload(
                                        item.displayTitle,
                                        item.secondaryTitle,
                                        item.bestPosterImage,
                                        "زیرنویس ${sub.label}",
                                        "زیرنویس فارسی",
                                        sub.url,
                                        null
                                    ) { ok ->
                                        scope.launch {
                                            snackbarHostState.showSnackbar(if (ok) downloadStartedMsg else noDownloadMsg)
                                        }
                                    }
                                }
                            )
                        }
                    } else if (item.seasons.isEmpty()) {
                        item(key = "links_empty_section") {
                            Text(
                                text = noStreamMsg,
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 24.dp)
                            )
                        }
                    }
                }

                // Series Seasons & Episodes Section (shown inside LINKS tab)
                if (selectedTab == DetailSectionTab.LINKS && item.seasons.isNotEmpty()) {
                    item(key = "seasons_header") {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(top = 24.dp),
                            verticalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Text(
                                text = stringResource(R.string.detail_seasons_title),
                                style = MaterialTheme.typography.titleMedium,
                                color = MaterialTheme.colorScheme.onBackground,
                                modifier = Modifier.padding(horizontal = 16.dp)
                            )

                            LazyRow(
                                contentPadding = PaddingValues(horizontal = 16.dp),
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                                modifier = Modifier.testTag("season_selector_row")
                            ) {
                                itemsIndexed(
                                    items = item.seasons,
                                    key = { idx, s -> "${s.id}_$idx" }
                                ) { index, season ->
                                    val selected = index == state.selectedSeasonIndex
                                    Surface(
                                        onClick = {
                                            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                            viewModel.selectSeason(index)
                                        },
                                        shape = RoundedCornerShape(12.dp),
                                        color = if (selected) MaterialTheme.colorScheme.primary
                                        else MaterialTheme.colorScheme.surface,
                                        border = if (selected) null
                                        else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                                        modifier = Modifier
                                            .height(42.dp)
                                            .testTag("season_tab_${season.seasonNumber}")
                                    ) {
                                        Box(
                                            contentAlignment = Alignment.Center,
                                            modifier = Modifier.padding(horizontal = 16.dp)
                                        ) {
                                            Text(
                                                text = season.title.ifBlank {
                                                    stringResource(R.string.detail_season_label, season.seasonNumber)
                                                },
                                                style = MaterialTheme.typography.labelLarge,
                                                color = if (selected) MaterialTheme.colorScheme.onPrimary
                                                else MaterialTheme.colorScheme.onSurface
                                            )
                                        }
                                    }
                                }
                            }
                            Spacer(Modifier.height(4.dp))
                        }
                    }

                    val episodes = activeSeason?.episodes.orEmpty()
                    val seasonDubbedCount = episodes.sumOf { ep ->
                        ep.streams.ifEmpty { item.streams }.count { it.isDubbed }
                    }
                    val seasonSubtitledCount = episodes.sumOf { ep ->
                        ep.streams.ifEmpty { item.streams }.count { it.isSubtitled }
                    }

                    if (seasonDubbedCount > 0 || seasonSubtitledCount > 0) {
                        item(key = "season_audio_version_filter") {
                            AudioVersionFilterBar(
                                selected = selectedAudioVersion,
                                dubbedCount = seasonDubbedCount,
                                subtitledCount = seasonSubtitledCount,
                                onSelect = { selectedAudioVersion = it },
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
                            )
                        }
                    }

                    val downloadableCount = episodes.count { ep ->
                        pickPreferredStreamIndex(ep.streams.ifEmpty { item.streams }, selectedAudioVersion) >= 0
                    }
                    if (downloadableCount > 0 && activeSeason != null) {
                        item(key = "batch_download_season_${activeSeason.seasonNumber}") {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(horizontal = 16.dp, vertical = 6.dp),
                                horizontalArrangement = Arrangement.End
                            ) {
                                Surface(
                                    onClick = {
                                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                        var queued = 0
                                        episodes.forEach { ep ->
                                            val epStreams = ep.streams.ifEmpty { item.streams }
                                            val bestIdx = pickPreferredStreamIndex(epStreams, selectedAudioVersion)
                                            val best = epStreams.getOrNull(bestIdx)
                                                ?.let { bestDownloadableStream(it, epStreams) }
                                            if (best != null) {
                                                queued++
                                                onDownload(
                                                    item.displayTitle,
                                                    "فصل ${ep.seasonNumber} • قسمت ${ep.episodeNumber}",
                                                    ep.thumbnailUrl ?: item.bestPosterImage,
                                                    best.label,
                                                    best.effectiveAudioTag,
                                                    best.url,
                                                    ep.subtitles.ifEmpty { item.subtitles }.firstOrNull()?.url
                                                ) {}
                                            }
                                        }
                                        if (queued > 0) {
                                            scope.launch {
                                                snackbarHostState.showSnackbar(
                                                    context.getString(R.string.detail_download_season_started, queued)
                                                )
                                            }
                                        } else {
                                            scope.launch { snackbarHostState.showSnackbar(noDownloadMsg) }
                                        }
                                    },
                                    color = MaterialTheme.colorScheme.primaryContainer,
                                    shape = RoundedCornerShape(10.dp),
                                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
                                    modifier = Modifier.testTag("download_entire_season_button")
                                ) {
                                    Row(
                                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 7.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.Download,
                                            contentDescription = null,
                                            tint = MaterialTheme.colorScheme.primary,
                                            modifier = Modifier.size(16.dp)
                                        )
                                        val versionSuffix = when (selectedAudioVersion) {
                                            AudioVersionFilter.DUBBED -> " • دوبله"
                                            AudioVersionFilter.SUBTITLED -> " • زیرنویس"
                                            AudioVersionFilter.ALL -> ""
                                        }
                                        Text(
                                            text = "${stringResource(R.string.detail_download_season)}$versionSuffix ($downloadableCount)",
                                            style = MaterialTheme.typography.labelMedium,
                                            color = MaterialTheme.colorScheme.primary,
                                            fontWeight = FontWeight.Bold
                                        )
                                    }
                                }
                            }
                        }
                    }

                    itemsIndexed(
                        items = episodes,
                        key = { _, ep -> ep.id }
                    ) { epIndex, episode ->
                        val epSubtitle = "فصل ${episode.seasonNumber} • قسمت ${episode.episodeNumber}"
                        val epKey = UserLibraryRepository.buildEpisodeProgressKey(item.detailKey, epSubtitle)
                        val epProg = episodeProgress[epKey] ?: 0f
                        val isWatched = epKey in watchedKeys || epProg >= 0.85f
                        val epStreams = episode.streams.ifEmpty { item.streams }
                        EpisodeRowCard(
                            episode = episode,
                            hasDubbed = epStreams.any { it.isDubbed },
                            hasSubtitled = epStreams.any { it.isSubtitled } || episode.subtitles.isNotEmpty(),
                            progressFraction = epProg,
                            isWatched = isWatched,
                            onPlayClick = {
                                if (epStreams.isNotEmpty()) {
                                    val startIndex = pickPreferredStreamIndex(epStreams, selectedAudioVersion).coerceAtLeast(0)
                                    val nextQueue = buildEpisodeQueue(item, episodes.drop(epIndex + 1), selectedAudioVersion)
                                    onPlay(
                                        PlaybackPayload(
                                            titleKey = item.detailKey,
                                            title = item.displayTitle,
                                            subtitle = "$epSubtitle — ${episode.title}",
                                            posterUrl = item.bestPosterImage,
                                            backdropUrl = episode.thumbnailUrl ?: item.bestBannerImage,
                                            streams = epStreams,
                                            subtitles = episode.subtitles.ifEmpty { item.subtitles },
                                            initialStreamIndex = startIndex,
                                            nextEpisodes = nextQueue
                                        )
                                    )
                                } else {
                                    scope.launch { snackbarHostState.showSnackbar(noStreamMsg) }
                                }
                            },
                            onDownloadClick = {
                                val subs = episode.subtitles.ifEmpty { item.subtitles }
                                if (epStreams.isNotEmpty() || subs.isNotEmpty()) {
                                    downloadTarget = DownloadTarget(
                                        title = item.displayTitle,
                                        subtitle = epSubtitle,
                                        posterUrl = episode.thumbnailUrl ?: item.bestPosterImage,
                                        streams = epStreams,
                                        subtitles = subs,
                                        initialVersion = selectedAudioVersion
                                    )
                                } else {
                                    scope.launch { snackbarHostState.showSnackbar(noDownloadMsg) }
                                }
                            },
                            modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
                        )
                    }
                }

                // TAB 3: Related / Similar Titles Rail
                if (selectedTab == DetailSectionTab.SIMILAR) {
                    if (state.relatedTitles.isNotEmpty()) {
                        item(key = "related_section") {
                            RelatedTitlesSection(
                                related = state.relatedTitles,
                                onTitleClick = onRelatedTitleClick
                            )
                        }
                    } else {
                        item(key = "related_empty_section") {
                            Text(
                                text = stringResource(R.string.detail_similar_empty),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.padding(horizontal = 16.dp, vertical = 24.dp)
                            )
                        }
                    }
                }
            }

            DetailActionBar(
                isResume = savedProgress != null,
                hasTrailer = !item.trailerUrl.isNullOrBlank(),
                onPlay = {
                    if (primaryPayload != null) {
                        onPlay(primaryPayload)
                    } else {
                        scope.launch { snackbarHostState.showSnackbar(noStreamMsg) }
                    }
                },
                onDownload = {
                    val target = resolvePrimaryDownloadTarget(item, selectedAudioVersion)
                    if (target != null) {
                        downloadTarget = target
                    } else {
                        scope.launch { snackbarHostState.showSnackbar(noDownloadMsg) }
                    }
                },
                onTrailer = {
                    onPlay(
                        PlaybackPayload(
                            titleKey = "",
                            title = "${item.displayTitle} — پیش‌نمایش",
                            posterUrl = item.bestPosterImage,
                            backdropUrl = item.bestBannerImage,
                            streams = listOf(StreamSource("پیش‌نمایش", item.trailerUrl.orEmpty()))
                        )
                    )
                },
                onExternal = {
                    val firstUrl = primaryPayload?.streams?.firstOrNull()?.url
                    if (!firstUrl.isNullOrBlank()) {
                        openExternalPlayer(firstUrl, item.displayTitle)
                    } else {
                        scope.launch { snackbarHostState.showSnackbar(noStreamMsg) }
                    }
                },
                onShare = { shareTitle(item) },
                modifier = Modifier.align(Alignment.BottomCenter)
            )
        }
    }

    downloadTarget?.let { target ->
        DownloadQualitySheet(
            target = target,
            onSelectStream = { stream ->
                downloadTarget = null
                val downloadStream = bestDownloadableStream(stream, target.streams)
                if (downloadStream == null) {
                    scope.launch { snackbarHostState.showSnackbar(noDownloadMsg) }
                } else {
                    onDownload(
                        target.title,
                        target.subtitle,
                        target.posterUrl,
                        downloadStream.label,
                        downloadStream.effectiveAudioTag,
                        downloadStream.url,
                        target.subtitles.firstOrNull()?.url
                    ) { ok ->
                        scope.launch {
                            snackbarHostState.showSnackbar(
                                when {
                                    !ok -> noDownloadMsg
                                    downloadStream.url != stream.url -> downloadFallbackMsg
                                    else -> downloadStartedMsg
                                }
                            )
                        }
                    }
                }
            },
            onSelectSubtitle = { sub ->
                downloadTarget = null
                onDownload(
                    target.title,
                    target.subtitle,
                    target.posterUrl,
                    "زیرنویس ${sub.label}",
                    "زیرنویس فارسی",
                    sub.url,
                    null
                ) { ok ->
                    scope.launch {
                        snackbarHostState.showSnackbar(if (ok) downloadStartedMsg else noDownloadMsg)
                    }
                }
            },
            onDismiss = { downloadTarget = null }
        )
    }

    activeTagSheet?.let { (tagLabel, matching) ->
        TagFilteredTitlesSheet(
            tagTitle = tagLabel,
            matchingTitles = matching,
            onTitleClick = onRelatedTitleClick,
            onDismiss = { activeTagSheet = null }
        )
    }
}

private fun pickPreferredStreamIndex(
    streams: List<StreamSource>,
    version: AudioVersionFilter,
    strictVersion: Boolean = false
): Int {
    if (streams.isEmpty()) return -1
    return when (version) {
        AudioVersionFilter.DUBBED -> {
            val idx = streams.indexOfFirst { it.isDubbed }
            if (idx >= 0) idx else if (strictVersion) -1 else 0
        }
        AudioVersionFilter.SUBTITLED -> {
            val idx = streams.indexOfFirst { it.isSubtitled && !it.isDubbed }
                .takeIf { it >= 0 }
                ?: streams.indexOfFirst { it.isSubtitled }
            if (idx >= 0) idx else if (strictVersion) -1 else 0
        }
        AudioVersionFilter.ALL -> 0
    }
}

private fun buildEpisodeQueue(
    item: MediaTitle,
    remainingInSeason: List<EpisodeItem>,
    preferredVersion: AudioVersionFilter = AudioVersionFilter.ALL
): List<PlaybackPayload> {
    return remainingInSeason.mapNotNull { ep ->
        val streams = ep.streams.ifEmpty { item.streams }
        if (streams.isEmpty()) null else PlaybackPayload(
            titleKey = item.detailKey,
            title = item.displayTitle,
            subtitle = "فصل ${ep.seasonNumber} • قسمت ${ep.episodeNumber} — ${ep.title}",
            posterUrl = item.bestPosterImage,
            backdropUrl = ep.thumbnailUrl ?: item.bestBannerImage,
            streams = streams,
            subtitles = ep.subtitles.ifEmpty { item.subtitles },
            initialStreamIndex = pickPreferredStreamIndex(streams, preferredVersion).coerceAtLeast(0)
        )
    }
}

private fun resolvePrimaryPlayback(
    item: MediaTitle,
    resumeMs: Long,
    preferredVersion: AudioVersionFilter = AudioVersionFilter.ALL,
    strictVersion: Boolean = false
): PlaybackPayload? {
    if (item.streams.isNotEmpty()) {
        val idx = pickPreferredStreamIndex(item.streams, preferredVersion, strictVersion)
        if (idx >= 0) {
            return PlaybackPayload(
                titleKey = item.detailKey,
                title = item.displayTitle,
                subtitle = item.secondaryTitle,
                posterUrl = item.bestPosterImage,
                backdropUrl = item.bestBannerImage,
                streams = item.streams,
                subtitles = item.subtitles,
                initialStreamIndex = idx,
                resumePositionMs = resumeMs
            )
        }
    }
    val allEpisodes = item.seasons.flatMap { it.episodes }
    val firstIndex = allEpisodes.indexOfFirst {
        pickPreferredStreamIndex(it.streams, preferredVersion, strictVersion) >= 0
    }
    if (firstIndex >= 0) {
        val ep = allEpisodes[firstIndex]
        val startIdx = pickPreferredStreamIndex(ep.streams, preferredVersion, strictVersion).coerceAtLeast(0)
        return PlaybackPayload(
            titleKey = item.detailKey,
            title = item.displayTitle,
            subtitle = "فصل ${ep.seasonNumber} • قسمت ${ep.episodeNumber}",
            posterUrl = item.bestPosterImage,
            backdropUrl = ep.thumbnailUrl ?: item.bestBannerImage,
            streams = ep.streams,
            subtitles = ep.subtitles.ifEmpty { item.subtitles },
            initialStreamIndex = startIdx,
            resumePositionMs = resumeMs,
            nextEpisodes = buildEpisodeQueue(item, allEpisodes.drop(firstIndex + 1), preferredVersion)
        )
    }
    return null
}

private fun resolvePrimaryDownloadTarget(
    item: MediaTitle,
    preferredVersion: AudioVersionFilter = AudioVersionFilter.ALL
): DownloadTarget? {
    if (item.streams.isNotEmpty() || item.subtitles.isNotEmpty()) {
        return DownloadTarget(
            title = item.displayTitle,
            subtitle = item.secondaryTitle,
            posterUrl = item.bestPosterImage,
            streams = item.streams,
            subtitles = item.subtitles,
            initialVersion = preferredVersion
        )
    }
    val firstEpisode = item.seasons
        .asSequence()
        .flatMap { it.episodes.asSequence() }
        .firstOrNull { it.streams.isNotEmpty() || it.subtitles.isNotEmpty() }

    if (firstEpisode != null) {
        return DownloadTarget(
            title = item.displayTitle,
            subtitle = "فصل ${firstEpisode.seasonNumber} • قسمت ${firstEpisode.episodeNumber}",
            posterUrl = firstEpisode.thumbnailUrl ?: item.bestPosterImage,
            streams = firstEpisode.streams,
            subtitles = firstEpisode.subtitles.ifEmpty { item.subtitles },
            initialVersion = preferredVersion
        )
    }
    return null
}

@Composable
private fun DetailUtilityChip(
    icon: ImageVector,
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Surface(
        onClick = onClick,
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(12.dp),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = modifier.height(44.dp)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp),
            horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                imageVector = icon,
                contentDescription = label,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.size(17.dp)
            )
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurface,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

@Composable
private fun DetailActionBar(
    isResume: Boolean,
    hasTrailer: Boolean,
    onPlay: () -> Unit,
    onDownload: () -> Unit,
    onTrailer: () -> Unit,
    onExternal: () -> Unit,
    onShare: () -> Unit,
    modifier: Modifier = Modifier
) {
    val isTv = LocalTvMode.current
    val horizontal = if (isTv) 48.dp else 16.dp
    Surface(
        color = MaterialTheme.colorScheme.surface,
        modifier = modifier.fillMaxWidth()
    ) {
        Column {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(1.dp)
                    .background(MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f))
            )
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(horizontal = horizontal, vertical = 12.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(
                    modifier = Modifier.weight(1f, fill = false),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Button(
                        onClick = onPlay,
                        shape = CardShape,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = MaterialTheme.colorScheme.primary,
                            contentColor = MaterialTheme.colorScheme.onPrimary
                        ),
                        modifier = Modifier
                            .height(52.dp)
                            .widthIn(min = if (isTv) 240.dp else 168.dp)
                            .testTag("detail_play_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.PlayArrow,
                            contentDescription = null,
                            modifier = Modifier.size(22.dp)
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = if (isResume) {
                                stringResource(R.string.continue_watching_resume)
                            } else {
                                stringResource(R.string.action_play)
                            },
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1
                        )
                    }

                    OutlinedButton(
                        onClick = onDownload,
                        shape = CardShape,
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                        modifier = Modifier
                            .height(52.dp)
                            .testTag("detail_download_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Download,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(19.dp)
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            text = stringResource(R.string.action_download),
                            style = MaterialTheme.typography.titleSmall,
                            color = MaterialTheme.colorScheme.onSurface,
                            maxLines = 1
                        )
                    }
                }

                Row(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    if (hasTrailer) {
                        DetailUtilityChip(
                            icon = Icons.Rounded.Theaters,
                            label = stringResource(R.string.action_trailer),
                            onClick = onTrailer,
                            modifier = Modifier.testTag("detail_trailer_button")
                        )
                    }
                    DetailUtilityChip(
                        icon = Icons.AutoMirrored.Rounded.OpenInNew,
                        label = stringResource(R.string.action_external_player),
                        onClick = onExternal,
                        modifier = Modifier.testTag("detail_external_player_button")
                    )
                    DetailUtilityChip(
                        icon = Icons.Rounded.Share,
                        label = stringResource(R.string.action_share),
                        onClick = onShare,
                        modifier = Modifier.testTag("detail_share_inline_button")
                    )
                }
            }
        }
    }
}

@Composable
private fun DetailHeroHeader(
    item: MediaTitle,
    isBookmarked: Boolean,
    onBack: () -> Unit,
    onBookmarkClick: () -> Unit,
    onShareClick: () -> Unit,
    onGenreClick: (String) -> Unit = {}
) {
    val isTv = LocalTvMode.current
    val heroHeight = if (isTv) 620.dp else 470.dp
    val horizontal = if (isTv) 48.dp else 20.dp

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(heroHeight)
    ) {
        SubcomposeAsyncImage(
            model = ImageRequest.Builder(LocalContext.current)
                .data(item.bestBannerImage ?: item.bestPosterImage)
                .crossfade(true)
                .build(),
            contentDescription = item.displayTitle,
            contentScale = ContentScale.Crop,
            modifier = Modifier.fillMaxSize(),
            loading = { ShimmerBox(modifier = Modifier.fillMaxSize(), cornerRadius = 0.dp) },
            error = { PosterFallbackPlaceholder() }
        )

        // Vertical scrim: keeps the top icons legible and melts into the page below.
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        0.0f to ObsidianBlack.copy(alpha = 0.55f),
                        0.32f to Color.Transparent,
                        0.72f to ObsidianBlack.copy(alpha = 0.78f),
                        1.0f to ObsidianBlack
                    )
                )
        )

        // Side scrim under the copy column (the end side, right in RTL).
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.horizontalGradient(
                        0.0f to Color.Transparent,
                        0.6f to ObsidianBlack.copy(alpha = 0.45f),
                        1.0f to ObsidianBlack.copy(alpha = 0.9f)
                    )
                )
        )

        // Top Floating Row: Back + Bookmark + Share
        Row(
            modifier = Modifier
                .align(Alignment.TopCenter)
                .fillMaxWidth()
                .statusBarsPadding()
                .padding(horizontal = horizontal, vertical = 14.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Surface(
                color = ObsidianBlack.copy(alpha = 0.68f),
                shape = CircleShape,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant)
            ) {
                IconButton(
                    onClick = onBack,
                    modifier = Modifier.testTag("detail_back_button")
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.ArrowBack,
                        contentDescription = stringResource(R.string.action_back),
                        tint = MaterialTheme.colorScheme.onBackground
                    )
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Surface(
                    color = ObsidianBlack.copy(alpha = 0.68f),
                    shape = CircleShape,
                    border = BorderStroke(
                        1.dp,
                        if (isBookmarked) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.outlineVariant
                    )
                ) {
                    IconButton(
                        onClick = onBookmarkClick,
                        modifier = Modifier.testTag("detail_bookmark_button")
                    ) {
                        Icon(
                            imageVector = if (isBookmarked) Icons.Rounded.Bookmark
                            else Icons.Rounded.BookmarkBorder,
                            contentDescription = stringResource(R.string.action_bookmark),
                            tint = if (isBookmarked) MaterialTheme.colorScheme.primary
                            else MaterialTheme.colorScheme.onBackground
                        )
                    }
                }

                Surface(
                    color = ObsidianBlack.copy(alpha = 0.68f),
                    shape = CircleShape,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant)
                ) {
                    IconButton(
                        onClick = onShareClick,
                        modifier = Modifier.testTag("detail_share_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Share,
                            contentDescription = stringResource(R.string.action_share),
                            tint = MaterialTheme.colorScheme.onBackground
                        )
                    }
                }
            }
        }

        // Title, rating, genres and description sitting on the backdrop.
        Column(
            modifier = Modifier
                .align(Alignment.TopEnd)
                .padding(
                    top = if (isTv) 104.dp else 78.dp,
                    start = horizontal,
                    end = horizontal
                )
                .widthIn(max = if (isTv) 760.dp else 520.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(
                text = item.displayTitle,
                style = MaterialTheme.typography.headlineMedium,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Bold,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis
            )

            if (!item.secondaryTitle.isNullOrBlank()) {
                Text(
                    text = item.secondaryTitle!!,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                item.year?.let { year ->
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.55f),
                        shape = RoundedCornerShape(8.dp),
                        border = BorderStroke(0.5.dp, Color.White.copy(alpha = 0.14f))
                    ) {
                        Text(
                            text = year,
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onBackground,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp)
                        )
                    }
                }

                item.rating?.let { rating ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Surface(
                            color = RatingGold,
                            shape = RoundedCornerShape(4.dp)
                        ) {
                            Text(
                                text = "IMDb",
                                style = MaterialTheme.typography.labelSmall,
                                color = ObsidianBlack,
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier.padding(horizontal = 5.dp, vertical = 2.dp)
                            )
                        }
                        Text(
                            text = rating,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onBackground,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = "/10",
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }

                if (item.effectiveHasDubbed || item.effectiveHasSubtitle) {
                    DubSubBadgeRow(
                        isDubbed = item.effectiveHasDubbed,
                        hasSubtitle = item.effectiveHasSubtitle
                    )
                }
            }

            if (item.genres.isNotEmpty()) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        text = stringResource(R.string.detail_genres_label),
                        style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    item.genres.take(4).forEach { genreName ->
                        Surface(
                            onClick = { onGenreClick(genreName) },
                            color = Color.Transparent,
                            shape = RoundedCornerShape(6.dp)
                        ) {
                            Text(
                                text = genreName,
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onBackground
                            )
                        }
                    }
                }
            }

            if (!item.summary.isNullOrBlank()) {
                Text(
                    text = item.summary,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onBackground.copy(alpha = 0.82f),
                    maxLines = if (isTv) 4 else 3,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }

        // Cast names along the bottom of the artwork.
        if (item.cast.isNotEmpty()) {
            Row(
                modifier = Modifier
                    .align(Alignment.BottomStart)
                    .padding(horizontal = horizontal, vertical = if (isTv) 24.dp else 18.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                item.cast.take(if (isTv) 6 else 3).forEach { person ->
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.55f),
                        shape = RoundedCornerShape(10.dp),
                        border = BorderStroke(0.5.dp, Color.White.copy(alpha = 0.14f))
                    ) {
                        Text(
                            text = person.name,
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onBackground,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun EpisodeRowCard(
    episode: EpisodeItem,
    hasDubbed: Boolean,
    hasSubtitled: Boolean,
    progressFraction: Float,
    isWatched: Boolean,
    onPlayClick: () -> Unit,
    onDownloadClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(
            1.dp,
            if (isWatched) Color(0xFF4CAF50).copy(alpha = 0.45f)
            else MaterialTheme.colorScheme.outlineVariant
        ),
        modifier = modifier
            .fillMaxWidth()
            .tvFocusBorder(CardShape)
            .clip(CardShape)
            .clickable(onClick = onPlayClick)
            .testTag("episode_card_${episode.id}")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(12.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .width(88.dp)
                    .height(58.dp)
                    .clip(RoundedCornerShape(10.dp))
                    .background(MaterialTheme.colorScheme.surfaceVariant),
                contentAlignment = Alignment.Center
            ) {
                if (!episode.thumbnailUrl.isNullOrBlank()) {
                    SubcomposeAsyncImage(
                        model = ImageRequest.Builder(LocalContext.current)
                            .data(episode.thumbnailUrl)
                            .crossfade(true)
                            .build(),
                        contentDescription = episode.title,
                        contentScale = ContentScale.Crop,
                        modifier = Modifier.fillMaxSize()
                    )
                } else {
                    Text(
                        text = "${episode.episodeNumber}",
                        style = MaterialTheme.typography.titleLarge,
                        color = MaterialTheme.colorScheme.primary,
                        fontWeight = FontWeight.Bold
                    )
                }

                if (progressFraction > 0.02f) {
                    LinearProgressIndicator(
                        progress = { progressFraction.coerceIn(0f, 1f) },
                        color = if (isWatched) Color(0xFF4CAF50) else MaterialTheme.colorScheme.primary,
                        trackColor = ObsidianBlack.copy(alpha = 0.6f),
                        modifier = Modifier
                            .align(Alignment.BottomCenter)
                            .fillMaxWidth()
                            .height(3.dp)
                    )
                }
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = "${stringResource(R.string.detail_episode_label, episode.episodeNumber)} — ${episode.title}",
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.onSurface,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false)
                    )
                    if (isWatched) {
                        Surface(
                            color = Color(0xFF4CAF50).copy(alpha = 0.18f),
                            shape = RoundedCornerShape(6.dp)
                        ) {
                            Text(
                                text = "✓ ${stringResource(R.string.detail_episode_watched)}",
                                style = MaterialTheme.typography.labelSmall,
                                color = Color(0xFF66BB6A),
                                fontWeight = FontWeight.Bold,
                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                            )
                        }
                    }
                }
                if (!episode.overview.isNullOrBlank()) {
                    Text(
                        text = episode.overview,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                }
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    if (hasDubbed || hasSubtitled) {
                        DubSubBadgeRow(
                            isDubbed = hasDubbed,
                            hasSubtitle = hasSubtitled,
                            compact = true
                        )
                    }
                    if (!episode.duration.isNullOrBlank()) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Schedule,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(13.dp)
                            )
                            Text(
                                text = episode.duration,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }

            IconButton(
                onClick = onDownloadClick,
                modifier = Modifier.testTag("episode_download_${episode.id}")
            ) {
                Icon(
                    imageVector = Icons.Rounded.Download,
                    contentDescription = stringResource(R.string.action_download),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.size(21.dp)
                )
            }

            Surface(
                color = MaterialTheme.colorScheme.primaryContainer,
                shape = CircleShape,
                modifier = Modifier.size(38.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Rounded.PlayArrow,
                        contentDescription = stringResource(R.string.action_play),
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(21.dp)
                    )
                }
            }
        }
    }
}
