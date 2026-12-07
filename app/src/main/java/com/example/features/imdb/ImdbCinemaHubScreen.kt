package com.example.features.imdb

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.OpenInNew
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.EmojiEvents
import androidx.compose.material.icons.rounded.Newspaper
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.R
import com.example.core.ApiConstants
import com.example.data.model.ImdbHubTab
import com.example.data.model.ImdbNewsItem
import com.example.data.model.UiState
import com.example.ui.components.EmptyStateView
import com.example.ui.components.ErrorStateView
import com.example.ui.theme.RatingGold
import com.example.ui.viewmodel.ImdbHubViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ImdbCinemaHubScreen(
    viewModel: ImdbHubViewModel,
    onSearchInApp: (String) -> Unit,
    onBack: () -> Unit,
    modifier: Modifier = Modifier
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val context = LocalContext.current
    val haptic = LocalHapticFeedback.current
    var selectedNews by remember { mutableStateOf<ImdbNewsItem?>(null) }

    fun openExternalUrl(url: String) {
        runCatching {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            context.startActivity(intent)
        }
    }

    val currentImdbPageUrl = when (state.selectedTab) {
        ImdbHubTab.BOX_OFFICE -> ApiConstants.IMDB_BOX_OFFICE_URL
        ImdbHubTab.CALENDAR -> ApiConstants.IMDB_CALENDAR_URL
        ImdbHubTab.NEWS -> ApiConstants.IMDB_MOVIE_NEWS_URL
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .statusBarsPadding()
            .navigationBarsPadding()
            .testTag("imdb_cinema_hub_screen")
    ) {
        // Header bar
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 8.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                IconButton(
                    onClick = onBack,
                    modifier = Modifier.testTag("imdb_hub_back_button")
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.ArrowBack,
                        contentDescription = stringResource(R.string.action_back),
                        tint = MaterialTheme.colorScheme.onBackground
                    )
                }
                Column {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Text(
                            text = stringResource(R.string.imdb_hub_title),
                            style = MaterialTheme.typography.titleLarge,
                            color = MaterialTheme.colorScheme.onBackground,
                            fontWeight = FontWeight.Bold
                        )
                        Surface(
                            color = RatingGold,
                            shape = RoundedCornerShape(6.dp)
                        ) {
                            Text(
                                text = "IMDb",
                                style = MaterialTheme.typography.labelSmall,
                                color = Color.Black,
                                fontWeight = FontWeight.Black,
                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                            )
                        }
                    }
                    Text(
                        text = stringResource(R.string.imdb_hub_subtitle),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(
                    onClick = { viewModel.refreshCurrentTab() },
                    modifier = Modifier.testTag("imdb_hub_refresh_button")
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Refresh,
                        contentDescription = stringResource(R.string.action_refresh),
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                IconButton(
                    onClick = { openExternalUrl(currentImdbPageUrl) },
                    modifier = Modifier.testTag("imdb_hub_open_browser_button")
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.OpenInNew,
                        contentDescription = stringResource(R.string.imdb_open_in_imdb),
                        tint = MaterialTheme.colorScheme.primary
                    )
                }
            }
        }

        // 3-Tab Segmented Switcher: Box Office | Release Calendar | Movie News
        ImdbHubTabBar(
            selected = state.selectedTab,
            onSelect = { tab ->
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                viewModel.selectTab(tab)
            },
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
        )

        Spacer(Modifier.height(4.dp))

        // Active Tab Body
        PullToRefreshBox(
            isRefreshing = state.isRefreshing,
            onRefresh = { viewModel.refreshCurrentTab() },
            modifier = Modifier
                .weight(1f)
                .fillMaxWidth()
        ) {
            when (state.selectedTab) {
                ImdbHubTab.BOX_OFFICE -> {
                    when (val ui = state.boxOfficeState) {
                        is UiState.Loading -> ImdbListSkeleton()
                        is UiState.Error -> ErrorStateView(
                            message = stringResource(R.string.imdb_error_load),
                            onRetry = { viewModel.retryCurrentTab() },
                            secondaryActionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onSecondaryAction = { openExternalUrl(ApiConstants.IMDB_BOX_OFFICE_URL) }
                        )
                        is UiState.Empty -> EmptyStateView(
                            icon = Icons.Rounded.EmojiEvents,
                            title = stringResource(R.string.imdb_empty_title),
                            subtitle = stringResource(R.string.imdb_empty_subtitle),
                            actionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onAction = { openExternalUrl(ApiConstants.IMDB_BOX_OFFICE_URL) }
                        )
                        is UiState.Success -> LazyColumn(
                            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                            verticalArrangement = Arrangement.spacedBy(12.dp),
                            modifier = Modifier
                                .fillMaxSize()
                                .testTag("imdb_boxoffice_list")
                        ) {
                            items(items = ui.data, key = { "bo_${it.rank}_${it.imdbId}" }) { item ->
                                BoxOfficeCard(
                                    item = item,
                                    onSearchInApp = onSearchInApp,
                                    onOpenImdb = ::openExternalUrl
                                )
                            }
                        }
                    }
                }

                ImdbHubTab.CALENDAR -> {
                    when (val ui = state.calendarState) {
                        is UiState.Loading -> ImdbListSkeleton()
                        is UiState.Error -> ErrorStateView(
                            message = stringResource(R.string.imdb_error_load),
                            onRetry = { viewModel.retryCurrentTab() },
                            secondaryActionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onSecondaryAction = { openExternalUrl(ApiConstants.IMDB_CALENDAR_URL) }
                        )
                        is UiState.Empty -> EmptyStateView(
                            icon = Icons.Rounded.CalendarMonth,
                            title = stringResource(R.string.imdb_empty_title),
                            subtitle = stringResource(R.string.imdb_empty_subtitle),
                            actionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onAction = { openExternalUrl(ApiConstants.IMDB_CALENDAR_URL) }
                        )
                        is UiState.Success -> LazyColumn(
                            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp),
                            modifier = Modifier
                                .fillMaxSize()
                                .testTag("imdb_calendar_list")
                        ) {
                            ui.data.forEach { group ->
                                item(key = "cal_hdr_${group.dateLabel}") {
                                    CalendarDateHeader(
                                        dateLabel = group.dateLabel,
                                        count = group.movies.size
                                    )
                                }
                                items(
                                    items = group.movies,
                                    key = { "cal_${group.dateLabel}_${it.imdbId}" }
                                ) { movie ->
                                    CalendarMovieCard(
                                        movie = movie,
                                        onSearchInApp = onSearchInApp,
                                        onOpenImdb = ::openExternalUrl
                                    )
                                }
                            }
                        }
                    }
                }

                ImdbHubTab.NEWS -> {
                    when (val ui = state.newsState) {
                        is UiState.Loading -> ImdbListSkeleton()
                        is UiState.Error -> ErrorStateView(
                            message = stringResource(R.string.imdb_error_load),
                            onRetry = { viewModel.retryCurrentTab() },
                            secondaryActionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onSecondaryAction = { openExternalUrl(ApiConstants.IMDB_MOVIE_NEWS_URL) }
                        )
                        is UiState.Empty -> EmptyStateView(
                            icon = Icons.Rounded.Newspaper,
                            title = stringResource(R.string.imdb_empty_title),
                            subtitle = stringResource(R.string.imdb_empty_subtitle),
                            actionLabel = stringResource(R.string.imdb_open_in_imdb),
                            onAction = { openExternalUrl(ApiConstants.IMDB_MOVIE_NEWS_URL) }
                        )
                        is UiState.Success -> LazyColumn(
                            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                            verticalArrangement = Arrangement.spacedBy(14.dp),
                            modifier = Modifier
                                .fillMaxSize()
                                .testTag("imdb_news_list")
                        ) {
                            items(items = ui.data, key = { "news_${it.id}" }) { article ->
                                MovieNewsCard(
                                    item = article,
                                    onClick = { selectedNews = article }
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    selectedNews?.let { article ->
        NewsReaderBottomSheet(
            item = article,
            onOpenFullArticle = ::openExternalUrl,
            onDismiss = { selectedNews = null }
        )
    }
}

private data class ImdbTabSpec(
    val tab: ImdbHubTab,
    val labelRes: Int,
    val icon: ImageVector
)

@Composable
private fun ImdbHubTabBar(
    selected: ImdbHubTab,
    onSelect: (ImdbHubTab) -> Unit,
    modifier: Modifier = Modifier
) {
    val tabs = listOf(
        ImdbTabSpec(ImdbHubTab.BOX_OFFICE, R.string.imdb_tab_boxoffice, Icons.Rounded.EmojiEvents),
        ImdbTabSpec(ImdbHubTab.CALENDAR, R.string.imdb_tab_calendar, Icons.Rounded.CalendarMonth),
        ImdbTabSpec(ImdbHubTab.NEWS, R.string.imdb_tab_news, Icons.Rounded.Newspaper)
    )

    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(14.dp),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = modifier
            .fillMaxWidth()
            .testTag("imdb_hub_tab_bar")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(4.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            tabs.forEach { spec ->
                val isSelected = selected == spec.tab
                Surface(
                    onClick = { onSelect(spec.tab) },
                    shape = RoundedCornerShape(10.dp),
                    color = if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
                    modifier = Modifier
                        .weight(1f)
                        .height(42.dp)
                        .testTag("imdb_tab_${spec.tab.routeArg}")
                ) {
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(5.dp, Alignment.CenterHorizontally),
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.padding(horizontal = 6.dp)
                    ) {
                        Icon(
                            imageVector = spec.icon,
                            contentDescription = null,
                            tint = if (isSelected) MaterialTheme.colorScheme.onPrimary
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.size(16.dp)
                        )
                        Text(
                            text = stringResource(spec.labelRes),
                            style = MaterialTheme.typography.labelMedium,
                            color = if (isSelected) MaterialTheme.colorScheme.onPrimary
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }
}
