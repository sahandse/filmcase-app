package com.example.features.home

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.ClosedCaption
import androidx.compose.material.icons.rounded.EmojiEvents
import androidx.compose.material.icons.rounded.LiveTv
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.Newspaper
import androidx.compose.material.icons.rounded.RecordVoiceOver
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Toys
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil.compose.SubcomposeAsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.model.ImdbHubTab
import com.example.data.model.MediaTitle
import com.example.ui.components.CardShape
import com.example.ui.components.PosterFallbackPlaceholder
import com.example.ui.components.tvFocusBorder
import com.example.ui.components.ShimmerBox
import com.example.ui.theme.ObsidianBlack
import com.example.ui.theme.RatingGold

enum class HomeMoodFilter {
    ALL,
    DUBBED,
    SUBTITLED,
    TOP_RATED,
    ANIMATION,
    SERIES,
    MOVIES
}

private data class MoodShortcutItem(
    val filter: HomeMoodFilter,
    val labelRes: Int,
    val icon: ImageVector,
    val accent: Color
)

@Composable
fun HomeQuickShortcutsStrip(
    selected: HomeMoodFilter,
    onSelect: (HomeMoodFilter) -> Unit
) {
    val shortcuts = listOf(
        MoodShortcutItem(HomeMoodFilter.ALL, R.string.home_mood_all, Icons.Rounded.AutoAwesome, Color(0xFFFF7A00)),
        MoodShortcutItem(HomeMoodFilter.DUBBED, R.string.home_mood_dubbed, Icons.Rounded.RecordVoiceOver, Color(0xFF4CAF50)),
        MoodShortcutItem(HomeMoodFilter.SUBTITLED, R.string.home_mood_subtitled, Icons.Rounded.ClosedCaption, Color(0xFF42A5F5)),
        MoodShortcutItem(HomeMoodFilter.TOP_RATED, R.string.home_mood_top_rated, Icons.Rounded.Star, RatingGold),
        MoodShortcutItem(HomeMoodFilter.ANIMATION, R.string.home_mood_animation, Icons.Rounded.Toys, Color(0xFF26C6DA)),
        MoodShortcutItem(HomeMoodFilter.SERIES, R.string.home_mood_series, Icons.Rounded.LiveTv, Color(0xFFAB47BC)),
        MoodShortcutItem(HomeMoodFilter.MOVIES, R.string.home_mood_movies, Icons.Rounded.Movie, Color(0xFFEF5350))
    )

    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("home_mood_shortcuts_row")
    ) {
        items(items = shortcuts, key = { it.filter.name }) { item ->
            val isSelected = selected == item.filter
            Surface(
                onClick = { onSelect(item.filter) },
                shape = RoundedCornerShape(12.dp),
                color = if (isSelected) item.accent.copy(alpha = 0.22f)
                else MaterialTheme.colorScheme.surface,
                border = BorderStroke(
                    1.dp,
                    if (isSelected) item.accent else MaterialTheme.colorScheme.outlineVariant
                ),
                modifier = Modifier
                    .height(40.dp)
                    .testTag("home_mood_${item.filter.name.lowercase()}")
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = item.icon,
                        contentDescription = null,
                        tint = if (isSelected) item.accent else item.accent.copy(alpha = 0.8f),
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        text = stringResource(item.labelRes),
                        style = MaterialTheme.typography.labelMedium,
                        color = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface,
                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                    )
                }
            }
        }
    }
}

private data class HomeImdbCardSpec(
    val tab: ImdbHubTab,
    val titleRes: Int,
    val descRes: Int,
    val icon: ImageVector,
    val accent: Color
)

@Composable
fun HomeImdbCinemaHubStrip(
    onOpenTab: (ImdbHubTab) -> Unit,
    modifier: Modifier = Modifier
) {
    val cards = listOf(
        HomeImdbCardSpec(
            tab = ImdbHubTab.BOX_OFFICE,
            titleRes = R.string.imdb_tab_boxoffice,
            descRes = R.string.imdb_card_boxoffice_desc,
            icon = Icons.Rounded.EmojiEvents,
            accent = RatingGold
        ),
        HomeImdbCardSpec(
            tab = ImdbHubTab.CALENDAR,
            titleRes = R.string.imdb_tab_calendar,
            descRes = R.string.imdb_card_calendar_desc,
            icon = Icons.Rounded.CalendarMonth,
            accent = Color(0xFF38BDF8)
        ),
        HomeImdbCardSpec(
            tab = ImdbHubTab.NEWS,
            titleRes = R.string.imdb_tab_news,
            descRes = R.string.imdb_card_news_desc,
            icon = Icons.Rounded.Newspaper,
            accent = Color(0xFFFF7A00)
        )
    )

    Column(
        modifier = modifier
            .fillMaxWidth()
            .testTag("home_imdb_hub_strip"),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = stringResource(R.string.imdb_hub_title),
                style = MaterialTheme.typography.titleMedium,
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
                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 1.dp)
                )
            }
        }

        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            cards.forEach { card ->
                Surface(
                    onClick = { onOpenTab(card.tab) },
                    shape = CardShape,
                    color = Color.Transparent,
                    border = BorderStroke(1.dp, card.accent.copy(alpha = 0.42f)),
                    modifier = Modifier
                        .weight(1f)
                        .height(106.dp)
                        .testTag("home_imdb_card_${card.tab.routeArg}")
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .background(
                                Brush.verticalGradient(
                                    listOf(
                                        card.accent.copy(alpha = 0.22f),
                                        MaterialTheme.colorScheme.surface
                                    )
                                )
                            )
                            .padding(12.dp),
                        verticalArrangement = Arrangement.SpaceBetween,
                        horizontalAlignment = Alignment.Start
                    ) {
                        Surface(
                            color = card.accent.copy(alpha = 0.20f),
                            shape = RoundedCornerShape(9.dp),
                            modifier = Modifier.size(34.dp)
                        ) {
                            Box(contentAlignment = Alignment.Center) {
                                Icon(
                                    imageVector = card.icon,
                                    contentDescription = null,
                                    tint = card.accent,
                                    modifier = Modifier.size(19.dp)
                                )
                            }
                        }

                        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text(
                                text = stringResource(card.titleRes),
                                style = MaterialTheme.typography.labelLarge,
                                color = Color.White,
                                fontWeight = FontWeight.Bold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                            Text(
                                text = stringResource(card.descRes),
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
    }
}

@Composable
fun TopTenRailSection(
    items: List<MediaTitle>,
    onTitleClick: (MediaTitle) -> Unit
) {
    if (items.isEmpty()) return
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Icon(
                imageVector = Icons.Rounded.LocalFireDepartment,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.size(22.dp)
            )
            Text(
                text = stringResource(R.string.home_top10_title),
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Bold
            )
        }

        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(14.dp),
            modifier = Modifier.testTag("home_top10_row")
        ) {
            itemsIndexed(
                items = items.take(10),
                key = { idx, t -> "top10_${idx}_${t.detailKey}" }
            ) { index, title ->
                TopTenPosterCard(
                    rank = index + 1,
                    item = title,
                    onClick = { onTitleClick(title) }
                )
            }
        }
    }
}

@Composable
private fun TopTenPosterCard(
    rank: Int,
    item: MediaTitle,
    onClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .width(154.dp)
            .tvFocusBorder(RoundedCornerShape(12.dp))
            .clickable(onClick = onClick)
            .testTag("top10_card_$rank")
    ) {
        Column(
            modifier = Modifier
                .padding(start = 26.dp)
                .fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(2f / 3f)
                    .clip(CardShape)
                    .background(MaterialTheme.colorScheme.surface)
                    .border(1.dp, MaterialTheme.colorScheme.outlineVariant, CardShape)
            ) {
                SubcomposeAsyncImage(
                    model = ImageRequest.Builder(LocalContext.current)
                        .data(item.bestPosterImage)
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
                                0.55f to Color.Transparent,
                                1.0f to ObsidianBlack.copy(alpha = 0.82f)
                            )
                        )
                )

                if (!item.rating.isNullOrBlank()) {
                    Surface(
                        color = ObsidianBlack.copy(alpha = 0.8f),
                        shape = RoundedCornerShape(7.dp),
                        modifier = Modifier
                            .align(Alignment.TopEnd)
                            .padding(7.dp)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Star,
                                contentDescription = null,
                                tint = RatingGold,
                                modifier = Modifier.size(11.dp)
                            )
                            Text(
                                text = item.rating,
                                style = MaterialTheme.typography.labelSmall,
                                color = Color.White
                            )
                        }
                    }
                }
            }

            Text(
                text = item.displayTitle,
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onBackground,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }

        // Giant stylized cinema rank number (outline + dark fill)
        Box(
            modifier = Modifier
                .align(Alignment.BottomStart)
                .offset(x = (-2).dp, y = (-18).dp)
        ) {
            val numberText = rank.toString()
            Text(
                text = numberText,
                style = TextStyle(
                    fontSize = 68.sp,
                    fontWeight = FontWeight.Black,
                    color = ObsidianBlack,
                    lineHeight = 68.sp
                )
            )
            Text(
                text = numberText,
                style = TextStyle(
                    fontSize = 68.sp,
                    fontWeight = FontWeight.Black,
                    color = MaterialTheme.colorScheme.primary,
                    lineHeight = 68.sp,
                    drawStyle = Stroke(width = 4.5f, join = StrokeJoin.Round)
                )
            )
        }
    }
}

fun matchesMoodFilter(item: MediaTitle, filter: HomeMoodFilter): Boolean = when (filter) {
    HomeMoodFilter.ALL -> true
    HomeMoodFilter.DUBBED -> item.effectiveHasDubbed
    HomeMoodFilter.SUBTITLED -> item.effectiveHasSubtitle
    HomeMoodFilter.TOP_RATED -> item.numericRating >= 7.0
    HomeMoodFilter.ANIMATION -> item.isKidsFriendly
    HomeMoodFilter.SERIES -> item.isSeries
    HomeMoodFilter.MOVIES -> !item.isSeries
}
