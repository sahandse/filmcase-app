package com.example.features.detail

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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ClosedCaption
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.Person
import androidx.compose.ui.graphics.Color
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import coil.compose.SubcomposeAsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.model.MediaTitle
import android.os.StatFs
import com.example.data.download.bestDirectStream
import com.example.data.download.directVideoStreams
import com.example.data.model.PersonCredit
import com.example.data.model.StreamSource
import com.example.data.model.SubtitleTrack
import com.example.ui.components.CardShape
import com.example.ui.components.PosterCard
import com.example.ui.components.tvFocusBorder

internal data class DownloadTarget(
    val title: String,
    val subtitle: String?,
    val posterUrl: String?,
    val streams: List<StreamSource>,
    val subtitles: List<SubtitleTrack>,
    val initialVersion: AudioVersionFilter = AudioVersionFilter.ALL
)

@Composable
internal fun CastRailSection(
    cast: List<PersonCredit>,
    onPersonClick: ((PersonCredit) -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    if (cast.isEmpty()) return
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(top = 20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            text = stringResource(R.string.detail_cast_title),
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onBackground,
            modifier = Modifier.padding(horizontal = 16.dp)
        )
        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("detail_cast_row")
        ) {
            items(items = cast, key = { "${it.name}_${it.role}" }) { person ->
                Column(
                    modifier = Modifier
                        .width(82.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .then(
                            if (onPersonClick != null) {
                                Modifier.clickable { onPersonClick(person) }
                            } else {
                                Modifier
                            }
                        )
                        .padding(vertical = 4.dp)
                        .testTag("cast_item_${person.name}"),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Box(
                        modifier = Modifier
                            .size(66.dp)
                            .clip(CircleShape)
                            .background(MaterialTheme.colorScheme.surface)
                            .border(1.dp, MaterialTheme.colorScheme.outlineVariant, CircleShape),
                        contentAlignment = Alignment.Center
                    ) {
                        if (!person.avatarUrl.isNullOrBlank()) {
                            SubcomposeAsyncImage(
                                model = ImageRequest.Builder(LocalContext.current)
                                    .data(person.avatarUrl)
                                    .crossfade(true)
                                    .build(),
                                contentDescription = person.name,
                                contentScale = ContentScale.Crop,
                                modifier = Modifier.fillMaxSize(),
                                error = {
                                    Icon(
                                        imageVector = Icons.Rounded.Person,
                                        contentDescription = null,
                                        tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                        modifier = Modifier.size(28.dp)
                                    )
                                }
                            )
                        } else {
                            Icon(
                                imageVector = Icons.Rounded.Person,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                modifier = Modifier.size(28.dp)
                            )
                        }
                    }
                    Text(
                        text = person.name,
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onBackground,
                        maxLines = 2,
                        textAlign = TextAlign.Center,
                        overflow = TextOverflow.Ellipsis
                    )
                    if (!person.role.isNullOrBlank()) {
                        Text(
                            text = person.role,
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.primary,
                            maxLines = 1,
                            textAlign = TextAlign.Center,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }
}

@Composable
internal fun RelatedTitlesSection(
    related: List<MediaTitle>,
    onTitleClick: (MediaTitle) -> Unit,
    modifier: Modifier = Modifier
) {
    if (related.isEmpty()) return
    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(top = 26.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Text(
            text = stringResource(R.string.detail_related_title),
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onBackground,
            modifier = Modifier.padding(horizontal = 16.dp)
        )
        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            modifier = Modifier.testTag("detail_related_row")
        ) {
            items(items = related, key = { "rel_${it.detailKey}" }) { item ->
                PosterCard(
                    item = item,
                    onClick = { onTitleClick(item) },
                    modifier = Modifier.width(122.dp)
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun DownloadQualitySheet(
    target: DownloadTarget,
    onSelectStream: (StreamSource) -> Unit,
    onSelectSubtitle: (SubtitleTrack) -> Unit,
    onDismiss: () -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    // HLS playlists have no single file to save, so they are not offered as download options.
    val directStreams = remember(target.streams) { directVideoStreams(target.streams) }
    val dubbedStreams = remember(directStreams) { directStreams.filter { it.isDubbed } }
    val subtitledOnlyStreams = remember(directStreams) { directStreams.filter { it.isSubtitled && !it.isDubbed } }
    val allSubtitledStreams = remember(directStreams) { directStreams.filter { it.isSubtitled } }
    val otherStreams = remember(directStreams) { directStreams.filter { !it.isDubbed && !it.isSubtitled } }

    var selectedVersion by remember(target) {
        val initial = when (target.initialVersion) {
            AudioVersionFilter.DUBBED -> if (dubbedStreams.isNotEmpty()) AudioVersionFilter.DUBBED else AudioVersionFilter.ALL
            AudioVersionFilter.SUBTITLED -> if (allSubtitledStreams.isNotEmpty()) AudioVersionFilter.SUBTITLED else AudioVersionFilter.ALL
            AudioVersionFilter.ALL -> AudioVersionFilter.ALL
        }
        mutableStateOf(initial)
    }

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
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = stringResource(R.string.download_sheet_title),
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onSurface,
                fontWeight = FontWeight.Bold
            )

            if (!target.subtitle.isNullOrBlank()) {
                Text(
                    text = "${target.title} — ${target.subtitle}",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }

            val context = LocalContext.current
            val freeBytes = remember {
                runCatching {
                    StatFs(context.filesDir.absolutePath).availableBytes
                }.getOrDefault(0L)
            }
            val bestStream = remember(directStreams, selectedVersion) {
                when (selectedVersion) {
                    AudioVersionFilter.DUBBED -> bestDirectStream(directStreams, dubbed = true)
                    AudioVersionFilter.SUBTITLED -> bestDirectStream(directStreams, subtitled = true)
                    AudioVersionFilter.ALL -> bestDirectStream(directStreams)
                }
            }

            if (freeBytes > 0L) {
                Text(
                    text = stringResource(R.string.download_free_space, formatStorage(freeBytes)),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }

            if (bestStream != null && directStreams.size > 1) {
                Surface(
                    onClick = { onSelectStream(bestStream) },
                    color = MaterialTheme.colorScheme.primaryContainer,
                    shape = CardShape,
                    border = BorderStroke(
                        1.dp,
                        MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)
                    ),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("download_best_version")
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
                                imageVector = Icons.Rounded.Download,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(18.dp)
                            )
                            Text(
                                text = stringResource(R.string.download_best_version),
                                style = MaterialTheme.typography.labelLarge,
                                color = MaterialTheme.colorScheme.primary,
                                fontWeight = FontWeight.Bold
                            )
                        }
                        Text(
                            text = bestStream.label,
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                }
            }

            if (directStreams.isEmpty()) {
                Text(
                    text = stringResource(R.string.download_no_direct_versions),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }

            if (dubbedStreams.isNotEmpty() || allSubtitledStreams.isNotEmpty()) {
                AudioVersionFilterBar(
                    selected = selectedVersion,
                    dubbedCount = dubbedStreams.size,
                    subtitledCount = allSubtitledStreams.size,
                    onSelect = { selectedVersion = it }
                )
            }

            when (selectedVersion) {
                AudioVersionFilter.DUBBED -> {
                    DownloadGroupHeader(
                        title = stringResource(R.string.detail_version_dubbed_header),
                        icon = Icons.Rounded.Mic,
                        tint = MaterialTheme.colorScheme.primary,
                        count = dubbedStreams.size
                    )
                    dubbedStreams.forEachIndexed { idx, stream ->
                        DownloadStreamOptionCard(
                            idx = idx,
                            stream = stream,
                            onSelect = { onSelectStream(stream) }
                        )
                    }
                }
                AudioVersionFilter.SUBTITLED -> {
                    DownloadGroupHeader(
                        title = stringResource(R.string.detail_version_subtitled_header),
                        icon = Icons.Rounded.ClosedCaption,
                        tint = SubtitledSkyBlue,
                        count = allSubtitledStreams.size
                    )
                    allSubtitledStreams.forEachIndexed { idx, stream ->
                        DownloadStreamOptionCard(
                            idx = idx,
                            stream = stream,
                            onSelect = { onSelectStream(stream) }
                        )
                    }
                }
                AudioVersionFilter.ALL -> {
                    val hasGrouped = dubbedStreams.isNotEmpty() || subtitledOnlyStreams.isNotEmpty()
                    if (dubbedStreams.isNotEmpty()) {
                        DownloadGroupHeader(
                            title = stringResource(R.string.detail_version_dubbed_header),
                            icon = Icons.Rounded.Mic,
                            tint = MaterialTheme.colorScheme.primary,
                            count = dubbedStreams.size
                        )
                        dubbedStreams.forEachIndexed { idx, stream ->
                            DownloadStreamOptionCard(
                                idx = idx,
                                stream = stream,
                                onSelect = { onSelectStream(stream) }
                            )
                        }
                    }
                    if (subtitledOnlyStreams.isNotEmpty()) {
                        DownloadGroupHeader(
                            title = stringResource(R.string.detail_version_subtitled_header),
                            icon = Icons.Rounded.ClosedCaption,
                            tint = SubtitledSkyBlue,
                            count = subtitledOnlyStreams.size
                        )
                        subtitledOnlyStreams.forEachIndexed { idx, stream ->
                            DownloadStreamOptionCard(
                                idx = dubbedStreams.size + idx,
                                stream = stream,
                                onSelect = { onSelectStream(stream) }
                            )
                        }
                    }
                    if (otherStreams.isNotEmpty()) {
                        if (hasGrouped) {
                            Text(
                                text = "${stringResource(R.string.detail_version_other_header)} (${otherStreams.size})",
                                style = MaterialTheme.typography.titleSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                fontWeight = FontWeight.Bold
                            )
                        }
                        otherStreams.forEachIndexed { idx, stream ->
                            DownloadStreamOptionCard(
                                idx = dubbedStreams.size + subtitledOnlyStreams.size + idx,
                                stream = stream,
                                onSelect = { onSelectStream(stream) }
                            )
                        }
                    }
                }
            }

            if (target.subtitles.isNotEmpty()) {
                Spacer(Modifier.height(4.dp))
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
                target.subtitles.forEachIndexed { idx, sub ->
                    Surface(
                        onClick = { onSelectSubtitle(sub) },
                        color = MaterialTheme.colorScheme.background,
                        shape = CardShape,
                        border = BorderStroke(1.dp, SubtitledSkyBlue.copy(alpha = 0.35f)),
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("download_subtitle_option_$idx")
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
                                    modifier = Modifier.size(20.dp)
                                )
                                Text(
                                    text = sub.label,
                                    style = MaterialTheme.typography.bodyLarge,
                                    color = MaterialTheme.colorScheme.onSurface
                                )
                            }
                            Icon(
                                imageVector = Icons.Rounded.Download,
                                contentDescription = stringResource(R.string.action_download),
                                tint = SubtitledSkyBlue,
                                modifier = Modifier.size(20.dp)
                            )
                        }
                    }
                }
            }

            Spacer(Modifier.height(12.dp))
        }
    }
}

private fun formatStorage(bytes: Long): String {
    val gb = bytes / (1024.0 * 1024.0 * 1024.0)
    val mb = bytes / (1024.0 * 1024.0)
    return when {
        gb >= 1.0 -> String.format(java.util.Locale.US, "%.1f GB", gb)
        else -> String.format(java.util.Locale.US, "%.0f MB", mb)
    }
}

@Composable
private fun DownloadGroupHeader(
    title: String,
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    tint: Color,
    count: Int
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Icon(
            imageVector = icon,
            contentDescription = null,
            tint = tint,
            modifier = Modifier.size(17.dp)
        )
        Text(
            text = "$title ($count)",
            style = MaterialTheme.typography.titleSmall,
            color = tint,
            fontWeight = FontWeight.Bold
        )
    }
}

@Composable
private fun DownloadStreamOptionCard(
    idx: Int,
    stream: StreamSource,
    onSelect: () -> Unit
) {
    val isSubOnly = stream.isSubtitled && !stream.isDubbed
    val accent = if (isSubOnly) SubtitledSkyBlue else MaterialTheme.colorScheme.primary
    Surface(
        onClick = onSelect,
        color = MaterialTheme.colorScheme.background,
        shape = CardShape,
        border = BorderStroke(
            1.dp,
            if (stream.isDubbed || stream.isSubtitled) accent.copy(alpha = 0.35f)
            else MaterialTheme.colorScheme.outlineVariant
        ),
        modifier = Modifier
            .fillMaxWidth()
            .tvFocusBorder(CardShape)
            .clip(CardShape)
            .testTag("download_quality_option_$idx")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 14.dp),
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
                val metaLine = listOfNotNull(stream.format, stream.fileSize).joinToString(" • ")
                if (metaLine.isNotBlank()) {
                    Text(
                        text = metaLine,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            Surface(
                color = accent,
                shape = CircleShape,
                modifier = Modifier.size(38.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.Rounded.Download,
                        contentDescription = stringResource(R.string.action_download),
                        tint = if (isSubOnly) Color.Black else MaterialTheme.colorScheme.onPrimary,
                        modifier = Modifier.size(20.dp)
                    )
                }
            }
        }
    }
}
