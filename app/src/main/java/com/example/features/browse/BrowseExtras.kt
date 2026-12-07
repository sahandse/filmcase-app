package com.example.features.browse

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.Public
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material.icons.rounded.WorkspacePremium
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.ui.theme.RatingGold
import com.example.ui.viewmodel.AudioLanguageFilter
import com.example.ui.viewmodel.BrowseCollectionPreset
import com.example.ui.viewmodel.BrowseUiState
import com.example.ui.viewmodel.YearRangeFilter

@Composable
fun BrowseInlineSearchBar(
    query: String,
    onQueryChange: (String) -> Unit,
    onClose: () -> Unit,
    modifier: Modifier = Modifier
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(12.dp),
        border = BorderStroke(
            1.dp,
            if (query.isNotBlank()) MaterialTheme.colorScheme.primary
            else MaterialTheme.colorScheme.outlineVariant
        ),
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 4.dp)
            .height(46.dp)
            .testTag("browse_inline_search_bar")
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Icon(
                imageVector = Icons.Rounded.Search,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.size(19.dp)
            )
            Box(
                modifier = Modifier.weight(1f),
                contentAlignment = Alignment.CenterStart
            ) {
                if (query.isEmpty()) {
                    Text(
                        text = stringResource(R.string.browse_inline_search_hint),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
                BasicTextField(
                    value = query,
                    onValueChange = onQueryChange,
                    singleLine = true,
                    textStyle = MaterialTheme.typography.bodyMedium.copy(
                        color = MaterialTheme.colorScheme.onBackground
                    ),
                    cursorBrush = SolidColor(MaterialTheme.colorScheme.primary),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("browse_inline_search_input")
                )
            }
            IconButton(
                onClick = {
                    if (query.isNotEmpty()) onQueryChange("") else onClose()
                },
                modifier = Modifier
                    .size(32.dp)
                    .testTag("browse_inline_search_clear")
            ) {
                Icon(
                    imageVector = Icons.Rounded.Close,
                    contentDescription = stringResource(R.string.action_close),
                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.size(18.dp)
                )
            }
        }
    }
}

private data class SmartCollectionSpec(
    val preset: BrowseCollectionPreset,
    val labelRes: Int,
    val icon: ImageVector,
    val accent: Color
)

@Composable
fun BrowseSmartCollectionsRow(
    selected: BrowseCollectionPreset,
    onSelect: (BrowseCollectionPreset) -> Unit,
    modifier: Modifier = Modifier
) {
    val haptic = LocalHapticFeedback.current
    val collections = listOf(
        SmartCollectionSpec(
            preset = BrowseCollectionPreset.MASTERPIECES,
            labelRes = R.string.collection_masterpieces,
            icon = Icons.Rounded.WorkspacePremium,
            accent = RatingGold
        ),
        SmartCollectionSpec(
            preset = BrowseCollectionPreset.NEW_RELEASES,
            labelRes = R.string.collection_new_releases,
            icon = Icons.Rounded.LocalFireDepartment,
            accent = Color(0xFFFF7A00)
        ),
        SmartCollectionSpec(
            preset = BrowseCollectionPreset.DUBBED_PICKS,
            labelRes = R.string.collection_dubbed_picks,
            icon = Icons.Rounded.Mic,
            accent = Color(0xFF34D399)
        ),
        SmartCollectionSpec(
            preset = BrowseCollectionPreset.UNDER_2_HOURS,
            labelRes = R.string.collection_under_2h,
            icon = Icons.Rounded.Timer,
            accent = Color(0xFF38BDF8)
        )
    )

    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = modifier
            .fillMaxWidth()
            .testTag("browse_smart_collections_row")
    ) {
        items(collections, key = { it.preset.name }) { spec ->
            val isSelected = selected == spec.preset
            Surface(
                onClick = {
                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                    onSelect(spec.preset)
                },
                shape = RoundedCornerShape(12.dp),
                color = Color.Transparent,
                border = BorderStroke(
                    width = if (isSelected) 1.5.dp else 1.dp,
                    color = if (isSelected) spec.accent else MaterialTheme.colorScheme.outlineVariant
                ),
                modifier = Modifier
                    .height(40.dp)
                    .testTag("collection_chip_${spec.preset.name.lowercase()}")
            ) {
                Row(
                    modifier = Modifier
                        .background(
                            Brush.horizontalGradient(
                                listOf(
                                    if (isSelected) spec.accent.copy(alpha = 0.28f) else spec.accent.copy(alpha = 0.10f),
                                    MaterialTheme.colorScheme.surface
                                )
                            )
                        )
                        .padding(horizontal = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Icon(
                        imageVector = spec.icon,
                        contentDescription = null,
                        tint = spec.accent,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        text = stringResource(spec.labelRes),
                        style = MaterialTheme.typography.labelMedium,
                        color = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface,
                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                    )
                }
            }
        }
    }
}

@Composable
fun BrowseCountryFilterRow(
    countries: List<String>,
    selectedCountry: String?,
    onSelectCountry: (String?) -> Unit,
    modifier: Modifier = Modifier
) {
    if (countries.isEmpty()) return
    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        modifier = modifier
            .fillMaxWidth()
            .testTag("browse_country_row")
    ) {
        item(key = "country_all") {
            val isSelected = selectedCountry == null
            Surface(
                onClick = { onSelectCountry(null) },
                shape = RoundedCornerShape(10.dp),
                color = if (isSelected) MaterialTheme.colorScheme.surfaceVariant else MaterialTheme.colorScheme.surface,
                border = BorderStroke(
                    1.dp,
                    if (isSelected) MaterialTheme.colorScheme.primary.copy(alpha = 0.6f)
                    else MaterialTheme.colorScheme.outlineVariant
                ),
                modifier = Modifier.height(32.dp)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Public,
                        contentDescription = null,
                        tint = if (isSelected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.size(13.dp)
                    )
                    Text(
                        text = stringResource(R.string.browse_country_all),
                        style = MaterialTheme.typography.labelSmall,
                        color = if (isSelected) MaterialTheme.colorScheme.onBackground
                        else MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
        items(countries, key = { it }) { country ->
            val isSelected = selectedCountry == country
            Surface(
                onClick = { onSelectCountry(country) },
                shape = RoundedCornerShape(10.dp),
                color = if (isSelected) MaterialTheme.colorScheme.primaryContainer
                else MaterialTheme.colorScheme.surface,
                border = BorderStroke(
                    1.dp,
                    if (isSelected) MaterialTheme.colorScheme.primary
                    else MaterialTheme.colorScheme.outlineVariant
                ),
                modifier = Modifier
                    .height(32.dp)
                    .testTag("country_chip_$country")
            ) {
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier.padding(horizontal = 10.dp)
                ) {
                    Text(
                        text = country,
                        style = MaterialTheme.typography.labelSmall,
                        color = if (isSelected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.onSurfaceVariant,
                        fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium
                    )
                }
            }
        }
    }
}

@Composable
fun BrowseActiveFiltersBar(
    resultCount: Int,
    state: BrowseUiState,
    onClearGenre: () -> Unit,
    onClearAudio: () -> Unit,
    onClearRating: () -> Unit,
    onClearYear: () -> Unit,
    onClearCountry: () -> Unit,
    onClearCollection: () -> Unit,
    onResetAll: () -> Unit,
    modifier: Modifier = Modifier
) {
    val activeChips = buildList<Pair<String, () -> Unit>> {
        state.selectedGenre?.let { add(it.name to onClearGenre) }
        when (state.collectionPreset) {
            BrowseCollectionPreset.MASTERPIECES -> add(stringResource(R.string.collection_masterpieces) to onClearCollection)
            BrowseCollectionPreset.NEW_RELEASES -> add(stringResource(R.string.collection_new_releases) to onClearCollection)
            BrowseCollectionPreset.DUBBED_PICKS -> add(stringResource(R.string.collection_dubbed_picks) to onClearCollection)
            BrowseCollectionPreset.UNDER_2_HOURS -> add(stringResource(R.string.collection_under_2h) to onClearCollection)
            BrowseCollectionPreset.NONE -> Unit
        }
        when (state.audioFilter) {
            AudioLanguageFilter.DUBBED -> add(stringResource(R.string.audio_filter_dubbed) to onClearAudio)
            AudioLanguageFilter.SUBTITLED -> add(stringResource(R.string.audio_filter_subtitled) to onClearAudio)
            AudioLanguageFilter.ALL -> Unit
        }
        if (state.minRating > 0.0) {
            add("IMDb +${state.minRating}" to onClearRating)
        }
        when (state.yearFilter) {
            YearRangeFilter.SINCE_2024 -> add("۲۰۲۴+" to onClearYear)
            YearRangeFilter.SINCE_2020 -> add("۲۰۲۰+" to onClearYear)
            YearRangeFilter.SINCE_2010 -> add("۲۰۱۰+" to onClearYear)
            YearRangeFilter.BEFORE_2010 -> add("کلاسیک" to onClearYear)
            YearRangeFilter.ALL -> Unit
        }
        state.selectedCountry?.let { add(it to onClearCountry) }
    }

    LazyRow(
        contentPadding = PaddingValues(horizontal = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalAlignment = Alignment.CenterVertically,
        modifier = modifier
            .fillMaxWidth()
            .testTag("browse_active_filters_bar")
    ) {
        item(key = "results_counter") {
            Text(
                text = stringResource(R.string.browse_results_count, resultCount),
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.padding(end = 4.dp)
            )
        }

        items(activeChips, key = { it.first }) { (label, onRemove) ->
            Surface(
                onClick = onRemove,
                shape = RoundedCornerShape(10.dp),
                color = MaterialTheme.colorScheme.primaryContainer,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.65f)),
                modifier = Modifier.height(30.dp)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 9.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = label,
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.primary,
                        fontWeight = FontWeight.Bold
                    )
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = stringResource(R.string.action_clear),
                        tint = MaterialTheme.colorScheme.primary,
                        modifier = Modifier.size(13.dp)
                    )
                }
            }
        }

        if (activeChips.size >= 2 || state.inlineQuery.isNotBlank()) {
            item(key = "reset_all_chip") {
                Surface(
                    onClick = onResetAll,
                    shape = RoundedCornerShape(10.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    modifier = Modifier
                        .height(30.dp)
                        .testTag("browse_reset_all_chip")
                ) {
                    Box(
                        contentAlignment = Alignment.Center,
                        modifier = Modifier.padding(horizontal = 10.dp)
                    ) {
                        Text(
                            text = stringResource(R.string.filter_reset),
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
        }
    }
}
