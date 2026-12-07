package com.example.features.detail

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ClosedCaption
import androidx.compose.material.icons.rounded.DeleteOutline
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.HighQuality
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Public
import androidx.compose.material.icons.rounded.Schedule
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.StarBorder
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.data.model.MediaTitle
import com.example.data.model.StreamSource
import com.example.data.model.SubtitleTrack
import com.example.data.model.UserTitleReview
import com.example.ui.components.CardShape
import com.example.ui.components.PosterCard
import com.example.ui.components.tvFocusBorder
import com.example.ui.theme.RatingGold

enum class DetailSectionTab {
    OVERVIEW,
    LINKS,
    SIMILAR
}

enum class AudioVersionFilter {
    ALL,
    DUBBED,
    SUBTITLED
}

internal val SubtitledSkyBlue = Color(0xFF38BDF8)

@Composable
internal fun StreamVersionBadge(
    stream: StreamSource,
    modifier: Modifier = Modifier
) {
    val tag = stream.effectiveAudioTag ?: return
    val isDual = stream.isDubbed && stream.isSubtitled
    val tint = when {
        isDual -> Color(0xFF22C55E)
        stream.isDubbed -> MaterialTheme.colorScheme.primary
        stream.isSubtitled -> SubtitledSkyBlue
        else -> MaterialTheme.colorScheme.primary
    }
    val icon = when {
        stream.isDubbed && !stream.isSubtitled -> Icons.Rounded.Mic
        else -> Icons.Rounded.ClosedCaption
    }
    Surface(
        color = tint.copy(alpha = 0.16f),
        shape = RoundedCornerShape(6.dp),
        border = BorderStroke(0.6.dp, tint.copy(alpha = 0.45f)),
        modifier = modifier
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(3.dp)
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = tint,
                modifier = Modifier.size(12.dp)
            )
            Text(
                text = tag,
                style = MaterialTheme.typography.labelSmall,
                color = tint,
                fontWeight = FontWeight.Bold
            )
        }
    }
}

@Composable
internal fun AudioVersionFilterBar(
    selected: AudioVersionFilter,
    dubbedCount: Int,
    subtitledCount: Int,
    onSelect: (AudioVersionFilter) -> Unit,
    modifier: Modifier = Modifier
) {
    if (dubbedCount == 0 && subtitledCount == 0) return
    val haptic = LocalHapticFeedback.current

    Column(
        modifier = modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        if (dubbedCount > 0 && subtitledCount > 0) {
            Surface(
                color = MaterialTheme.colorScheme.surface,
                shape = RoundedCornerShape(10.dp),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 12.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Mic,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(15.dp)
                    )
                    Icon(
                        imageVector = Icons.Rounded.ClosedCaption,
                        contentDescription = null,
                        tint = SubtitledSkyBlue,
                        modifier = Modifier.size(15.dp)
                    )
                    Text(
                        text = stringResource(R.string.detail_both_versions_available),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurface,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }

        Row(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("audio_version_filter_bar"),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            val allSelected = selected == AudioVersionFilter.ALL
            Surface(
                onClick = {
                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                    onSelect(AudioVersionFilter.ALL)
                },
                shape = RoundedCornerShape(10.dp),
                color = if (allSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surface,
                border = if (allSelected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                modifier = Modifier
                    .weight(1f)
                    .height(40.dp)
                    .testTag("audio_version_tab_all")
            ) {
                Box(contentAlignment = Alignment.Center, modifier = Modifier.padding(horizontal = 6.dp)) {
                    Text(
                        text = stringResource(R.string.audio_filter_all),
                        style = MaterialTheme.typography.labelMedium,
                        color = if (allSelected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurface,
                        fontWeight = if (allSelected) FontWeight.Bold else FontWeight.Medium,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }

            if (dubbedCount > 0) {
                val dubSelected = selected == AudioVersionFilter.DUBBED
                Surface(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        onSelect(AudioVersionFilter.DUBBED)
                    },
                    shape = RoundedCornerShape(10.dp),
                    color = if (dubSelected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.primary.copy(alpha = 0.12f),
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = if (dubSelected) 1f else 0.4f)),
                    modifier = Modifier
                        .weight(1.15f)
                        .height(40.dp)
                        .testTag("audio_version_tab_dubbed")
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp, Alignment.CenterHorizontally),
                        modifier = Modifier.padding(horizontal = 6.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Mic,
                            contentDescription = null,
                            tint = if (dubSelected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(14.dp)
                        )
                        Text(
                            text = "${stringResource(R.string.badge_dubbed)} ($dubbedCount)",
                            style = MaterialTheme.typography.labelMedium,
                            color = if (dubSelected) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.primary,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }

            if (subtitledCount > 0) {
                val subSelected = selected == AudioVersionFilter.SUBTITLED
                Surface(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        onSelect(AudioVersionFilter.SUBTITLED)
                    },
                    shape = RoundedCornerShape(10.dp),
                    color = if (subSelected) SubtitledSkyBlue else SubtitledSkyBlue.copy(alpha = 0.12f),
                    border = BorderStroke(1.dp, SubtitledSkyBlue.copy(alpha = if (subSelected) 1f else 0.4f)),
                    modifier = Modifier
                        .weight(1.15f)
                        .height(40.dp)
                        .testTag("audio_version_tab_subtitled")
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(4.dp, Alignment.CenterHorizontally),
                        modifier = Modifier.padding(horizontal = 6.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.ClosedCaption,
                            contentDescription = null,
                            tint = if (subSelected) Color.Black else SubtitledSkyBlue,
                            modifier = Modifier.size(14.dp)
                        )
                        Text(
                            text = "${stringResource(R.string.badge_subtitled)} ($subtitledCount)",
                            style = MaterialTheme.typography.labelMedium,
                            color = if (subSelected) Color.Black else SubtitledSkyBlue,
                            fontWeight = FontWeight.Bold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }
}

@Composable
internal fun DetailQuickSpecsGrid(
    item: MediaTitle,
    modifier: Modifier = Modifier
) {
    val unknown = stringResource(R.string.detail_spec_unknown)
    val durationValue = item.duration?.takeIf { it.isNotBlank() } ?: unknown
    val countryValue = item.country?.takeIf { it.isNotBlank() } ?: unknown
    val totalStreams = item.streams.size + item.seasons.sumOf { s -> s.episodes.sumOf { it.streams.size } }
    val qualityValue = when {
        item.seasons.isNotEmpty() -> stringResource(R.string.detail_spec_seasons_count, item.seasons.size)
        totalStreams > 0 -> stringResource(R.string.detail_spec_streams_count, totalStreams)
        else -> unknown
    }
    val audioValue = when {
        item.effectiveHasDubbed && item.effectiveHasSubtitle -> "دوبله + زیرنویس"
        item.effectiveHasDubbed -> stringResource(R.string.audio_filter_dubbed)
        item.effectiveHasSubtitle -> stringResource(R.string.audio_filter_subtitled)
        else -> "زبان اصلی"
    }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .testTag("detail_quick_specs_grid"),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            QuickSpecTile(
                icon = Icons.Rounded.Schedule,
                label = stringResource(R.string.detail_spec_duration),
                value = durationValue,
                modifier = Modifier.weight(1f)
            )
            QuickSpecTile(
                icon = Icons.Rounded.Public,
                label = stringResource(R.string.detail_spec_country),
                value = countryValue,
                modifier = Modifier.weight(1f)
            )
        }
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            QuickSpecTile(
                icon = Icons.Rounded.HighQuality,
                label = stringResource(R.string.detail_spec_qualities),
                value = qualityValue,
                modifier = Modifier.weight(1f)
            )
            QuickSpecTile(
                icon = Icons.Rounded.Mic,
                label = stringResource(R.string.detail_spec_audio),
                value = audioValue,
                modifier = Modifier.weight(1f)
            )
        }
    }
}

@Composable
private fun QuickSpecTile(
    icon: ImageVector,
    label: String,
    value: String,
    modifier: Modifier = Modifier
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(12.dp),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = modifier
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Surface(
                color = MaterialTheme.colorScheme.primaryContainer,
                shape = RoundedCornerShape(8.dp),
                modifier = Modifier.size(32.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = icon,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(17.dp)
                    )
                }
            }
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(2.dp)
            ) {
                Text(
                    text = label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Text(
                    text = value,
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurface,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
    }
}

@Composable
internal fun DetailSectionTabBar(
    selected: DetailSectionTab,
    onSelect: (DetailSectionTab) -> Unit,
    modifier: Modifier = Modifier
) {
    val haptic = LocalHapticFeedback.current
    val tabs = listOf(
        DetailSectionTab.OVERVIEW to stringResource(R.string.detail_tab_overview),
        DetailSectionTab.LINKS to stringResource(R.string.detail_tab_links),
        DetailSectionTab.SIMILAR to stringResource(R.string.detail_tab_similar)
    )

    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(14.dp),
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = modifier
            .fillMaxWidth()
            .testTag("detail_section_tab_bar")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(4.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            tabs.forEach { (tab, label) ->
                val isSelected = selected == tab
                Surface(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        onSelect(tab)
                    },
                    shape = RoundedCornerShape(10.dp),
                    color = if (isSelected) MaterialTheme.colorScheme.primary else Color.Transparent,
                    modifier = Modifier
                        .weight(1f)
                        .height(40.dp)
                        .testTag("detail_tab_${tab.name.lowercase()}")
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Text(
                            text = label,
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

@Composable
internal fun PersonalReviewCard(
    review: UserTitleReview?,
    onSave: (rating: Int, note: String) -> Unit,
    onClear: () -> Unit,
    modifier: Modifier = Modifier
) {
    val haptic = LocalHapticFeedback.current
    var rating by remember(review?.titleKey) { mutableIntStateOf(review?.rating ?: 0) }
    var note by remember(review?.titleKey) { mutableStateOf(review?.note ?: "") }

    LaunchedEffect(review) {
        if (review != null) {
            rating = review.rating
            note = review.note
        } else {
            rating = 0
            note = ""
        }
    }

    val isDirty = rating != (review?.rating ?: 0) || note.trim() != (review?.note ?: "")
    val hasSavedContent = review != null && (review.rating > 0 || review.note.isNotBlank())

    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
            .clip(CardShape)
            .tvFocusBorder(CardShape)
            .testTag("personal_review_card")
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(
                        text = stringResource(R.string.detail_review_title),
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.onSurface,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        text = stringResource(R.string.detail_review_subtitle),
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                if (hasSavedContent) {
                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            rating = 0
                            note = ""
                            onClear()
                        },
                        modifier = Modifier.testTag("personal_review_clear_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.DeleteOutline,
                            contentDescription = stringResource(R.string.detail_review_clear),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            // 1..5 Star Rating Selector
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
                verticalAlignment = Alignment.CenterVertically
            ) {
                (1..5).forEach { star ->
                    val filled = star <= rating
                    IconButton(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                            rating = if (rating == star) 0 else star
                        },
                        modifier = Modifier
                            .size(44.dp)
                            .testTag("personal_review_star_$star")
                    ) {
                        Icon(
                            imageVector = if (filled) Icons.Rounded.Star else Icons.Rounded.StarBorder,
                            contentDescription = "$star",
                            tint = if (filled) RatingGold else MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.size(30.dp)
                        )
                    }
                }
            }

            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                placeholder = {
                    Text(
                        text = stringResource(R.string.detail_review_note_hint),
                        style = MaterialTheme.typography.bodyMedium
                    )
                },
                minLines = 2,
                maxLines = 4,
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    focusedBorderColor = MaterialTheme.colorScheme.primary,
                    unfocusedBorderColor = MaterialTheme.colorScheme.outlineVariant,
                    focusedContainerColor = MaterialTheme.colorScheme.background,
                    unfocusedContainerColor = MaterialTheme.colorScheme.background
                ),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("personal_review_note_input")
            )

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End
            ) {
                Button(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        onSave(rating, note)
                    },
                    enabled = isDirty && (rating > 0 || note.isNotBlank()),
                    shape = RoundedCornerShape(12.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = MaterialTheme.colorScheme.primary,
                        contentColor = MaterialTheme.colorScheme.onPrimary
                    ),
                    modifier = Modifier
                        .height(44.dp)
                        .testTag("personal_review_save_button")
                ) {
                    Text(
                        text = stringResource(R.string.detail_review_save),
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }
    }
}

@Composable
internal fun DetailLinksComparisonSection(
    item: MediaTitle,
    selectedVersion: AudioVersionFilter = AudioVersionFilter.ALL,
    onSelectVersion: (AudioVersionFilter) -> Unit = {},
    onPlayStream: (Int) -> Unit,
    onDownloadStream: (StreamSource) -> Unit,
    onDownloadSubtitle: (SubtitleTrack) -> Unit,
    modifier: Modifier = Modifier
) {
    if (item.streams.isEmpty() && item.subtitles.isEmpty()) return

    val indexedStreams = remember(item.streams) {
        item.streams.mapIndexed { idx, s -> idx to s }
    }
    val dubbedStreams = remember(indexedStreams) { indexedStreams.filter { it.second.isDubbed } }
    val subtitledStreams = remember(indexedStreams) {
        indexedStreams.filter { it.second.isSubtitled && !it.second.isDubbed }
    }
    val otherStreams = remember(indexedStreams) {
        indexedStreams.filter { !it.second.isDubbed && !it.second.isSubtitled }
    }
    val allSubtitledStreams = remember(indexedStreams) {
        indexedStreams.filter { it.second.isSubtitled }
    }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 12.dp)
            .testTag("detail_links_comparison_section"),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            text = stringResource(R.string.detail_links_section_title),
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onBackground,
            fontWeight = FontWeight.Bold
        )

        if (dubbedStreams.isNotEmpty() || allSubtitledStreams.isNotEmpty()) {
            AudioVersionFilterBar(
                selected = selectedVersion,
                dubbedCount = dubbedStreams.size,
                subtitledCount = allSubtitledStreams.size,
                onSelect = onSelectVersion
            )
        }

        when (selectedVersion) {
            AudioVersionFilter.DUBBED -> {
                if (dubbedStreams.isEmpty()) {
                    Text(
                        text = stringResource(R.string.detail_version_empty),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                } else {
                    StreamVersionGroupBlock(
                        headerTitle = stringResource(R.string.detail_version_dubbed_header),
                        icon = Icons.Rounded.Mic,
                        accentColor = MaterialTheme.colorScheme.primary,
                        streams = dubbedStreams,
                        onPlayStream = onPlayStream,
                        onDownloadStream = onDownloadStream
                    )
                }
            }
            AudioVersionFilter.SUBTITLED -> {
                if (allSubtitledStreams.isEmpty()) {
                    Text(
                        text = stringResource(R.string.detail_version_empty),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                } else {
                    StreamVersionGroupBlock(
                        headerTitle = stringResource(R.string.detail_version_subtitled_header),
                        icon = Icons.Rounded.ClosedCaption,
                        accentColor = SubtitledSkyBlue,
                        streams = allSubtitledStreams,
                        onPlayStream = onPlayStream,
                        onDownloadStream = onDownloadStream
                    )
                }
            }
            AudioVersionFilter.ALL -> {
                val showGroupHeaders = dubbedStreams.isNotEmpty() || subtitledStreams.isNotEmpty()
                if (dubbedStreams.isNotEmpty()) {
                    StreamVersionGroupBlock(
                        headerTitle = stringResource(R.string.detail_version_dubbed_header),
                        icon = Icons.Rounded.Mic,
                        accentColor = MaterialTheme.colorScheme.primary,
                        streams = dubbedStreams,
                        onPlayStream = onPlayStream,
                        onDownloadStream = onDownloadStream
                    )
                }
                if (subtitledStreams.isNotEmpty()) {
                    StreamVersionGroupBlock(
                        headerTitle = stringResource(R.string.detail_version_subtitled_header),
                        icon = Icons.Rounded.ClosedCaption,
                        accentColor = SubtitledSkyBlue,
                        streams = subtitledStreams,
                        onPlayStream = onPlayStream,
                        onDownloadStream = onDownloadStream
                    )
                }
                if (otherStreams.isNotEmpty()) {
                    if (showGroupHeaders) {
                        StreamVersionGroupBlock(
                            headerTitle = stringResource(R.string.detail_version_other_header),
                            icon = Icons.Rounded.HighQuality,
                            accentColor = MaterialTheme.colorScheme.onSurfaceVariant,
                            streams = otherStreams,
                            onPlayStream = onPlayStream,
                            onDownloadStream = onDownloadStream
                        )
                    } else {
                        otherStreams.forEach { (origIdx, stream) ->
                            StreamLinkActionRow(
                                streamIndex = origIdx,
                                stream = stream,
                                onPlay = { onPlayStream(origIdx) },
                                onDownload = { onDownloadStream(stream) }
                            )
                        }
                    }
                }
            }
        }

        if (item.subtitles.isNotEmpty()) {
            Spacer(Modifier.height(2.dp))
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Icon(
                    imageVector = Icons.Rounded.ClosedCaption,
                    contentDescription = null,
                    tint = SubtitledSkyBlue,
                    modifier = Modifier.size(18.dp)
                )
                Text(
                    text = stringResource(R.string.download_subtitles_section),
                    style = MaterialTheme.typography.titleSmall,
                    color = SubtitledSkyBlue,
                    fontWeight = FontWeight.Bold
                )
            }
            item.subtitles.forEachIndexed { idx, sub ->
                Surface(
                    onClick = { onDownloadSubtitle(sub) },
                    color = MaterialTheme.colorScheme.surface,
                    shape = CardShape,
                    border = BorderStroke(1.dp, SubtitledSkyBlue.copy(alpha = 0.35f)),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("detail_sub_download_$idx")
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 14.dp, vertical = 12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.ClosedCaption,
                                contentDescription = null,
                                tint = SubtitledSkyBlue,
                                modifier = Modifier.size(19.dp)
                            )
                            Text(
                                text = sub.label,
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                        Icon(
                            imageVector = Icons.Rounded.Download,
                            contentDescription = stringResource(R.string.action_download),
                            tint = SubtitledSkyBlue,
                            modifier = Modifier.size(19.dp)
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun StreamVersionGroupBlock(
    headerTitle: String,
    icon: ImageVector,
    accentColor: Color,
    streams: List<Pair<Int, StreamSource>>,
    onPlayStream: (Int) -> Unit,
    onDownloadStream: (StreamSource) -> Unit
) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = accentColor,
                modifier = Modifier.size(17.dp)
            )
            Text(
                text = "$headerTitle (${streams.size})",
                style = MaterialTheme.typography.titleSmall,
                color = accentColor,
                fontWeight = FontWeight.Bold
            )
        }
        streams.forEach { (origIdx, stream) ->
            StreamLinkActionRow(
                streamIndex = origIdx,
                stream = stream,
                onPlay = { onPlayStream(origIdx) },
                onDownload = { onDownloadStream(stream) }
            )
        }
    }
}

@Composable
private fun StreamLinkActionRow(
    streamIndex: Int,
    stream: StreamSource,
    onPlay: () -> Unit,
    onDownload: () -> Unit
) {
    val borderColor = when {
        stream.isDubbed -> MaterialTheme.colorScheme.primary.copy(alpha = 0.35f)
        stream.isSubtitled -> SubtitledSkyBlue.copy(alpha = 0.35f)
        else -> MaterialTheme.colorScheme.outlineVariant
    }
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, borderColor),
        modifier = Modifier.fillMaxWidth()
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 12.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = stream.label,
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.onSurface,
                        fontWeight = FontWeight.Bold
                    )
                    StreamVersionBadge(stream = stream)
                }
                val meta = listOfNotNull(stream.format, stream.fileSize).joinToString(" • ")
                if (meta.isNotBlank()) {
                    Text(
                        text = meta,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Surface(
                    onClick = onDownload,
                    color = MaterialTheme.colorScheme.background,
                    shape = CircleShape,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    modifier = Modifier
                        .size(42.dp)
                        .testTag("detail_stream_download_$streamIndex")
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Rounded.Download,
                            contentDescription = stringResource(R.string.action_download),
                            tint = if (stream.isSubtitled && !stream.isDubbed) SubtitledSkyBlue
                            else MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(19.dp)
                        )
                    }
                }
                Surface(
                    onClick = onPlay,
                    color = if (stream.isSubtitled && !stream.isDubbed) SubtitledSkyBlue
                    else MaterialTheme.colorScheme.primary,
                    shape = CircleShape,
                    modifier = Modifier
                        .size(42.dp)
                        .testTag("detail_stream_play_$streamIndex")
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = Icons.Rounded.PlayArrow,
                            contentDescription = stringResource(R.string.action_play),
                            tint = if (stream.isSubtitled && !stream.isDubbed) Color.Black
                            else MaterialTheme.colorScheme.onPrimary,
                            modifier = Modifier.size(21.dp)
                        )
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun TagFilteredTitlesSheet(
    tagTitle: String,
    matchingTitles: List<MediaTitle>,
    onTitleClick: (MediaTitle) -> Unit,
    onDismiss: () -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = MaterialTheme.colorScheme.surface,
        contentColor = MaterialTheme.colorScheme.onSurface
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .navigationBarsPadding()
                .padding(horizontal = 16.dp, vertical = 8.dp)
                .testTag("tag_filtered_titles_sheet"),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Text(
                text = stringResource(R.string.detail_tag_sheet_title, tagTitle),
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onSurface,
                fontWeight = FontWeight.Bold
            )

            if (matchingTitles.isEmpty()) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 28.dp, horizontal = 12.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Movie,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(36.dp)
                    )
                    Text(
                        text = stringResource(R.string.detail_tag_sheet_empty, tagTitle),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        textAlign = TextAlign.Center
                    )
                }
            } else {
                LazyVerticalGrid(
                    columns = GridCells.Fixed(3),
                    contentPadding = PaddingValues(bottom = 24.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(max = 440.dp)
                ) {
                    items(items = matchingTitles, key = { "tag_${it.detailKey}" }) { match ->
                        PosterCard(
                            item = match,
                            onClick = {
                                onDismiss()
                                onTitleClick(match)
                            },
                            showSubtitleMeta = false
                        )
                    }
                }
            }
        }
    }
}
