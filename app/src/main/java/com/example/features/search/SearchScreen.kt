package com.example.features.search

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Casino
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.History
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Mic
import androidx.compose.material.icons.rounded.SearchOff
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import android.content.Intent
import android.speech.RecognizerIntent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.R
import com.example.data.model.MediaTitle
import com.example.ui.components.CardShape
import com.example.ui.components.EmptyStateView
import com.example.ui.components.ErrorStateView
import com.example.ui.components.LocalTvMode
import com.example.ui.components.PosterCard
import com.example.ui.components.tvFocusBorder
import com.example.ui.components.PosterGridSkeleton
import com.example.ui.viewmodel.SearchTypeFilter
import com.example.ui.viewmodel.SearchViewModel

private enum class SearchLocalPreset {
    ALL,
    HIGH_RATING,
    DUBBED,
    SUBTITLED,
    RECENT
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun SearchScreen(
    viewModel: SearchViewModel,
    recentSearches: List<String>,
    cachedPool: List<MediaTitle>,
    isKidsMode: Boolean,
    onRecordSearch: (String) -> Unit,
    onRemoveRecentSearch: (String) -> Unit,
    onClearRecentSearches: () -> Unit,
    onTitleClick: (MediaTitle) -> Unit,
    modifier: Modifier = Modifier
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val focusManager = LocalFocusManager.current
    val haptic = LocalHapticFeedback.current
    val context = LocalContext.current
    val isTv = LocalTvMode.current
    var localPreset by remember { mutableStateOf(SearchLocalPreset.ALL) }

    val speechLauncher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        val matches = result.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
        val spoken = matches?.firstOrNull()?.trim()
        if (!spoken.isNullOrBlank()) {
            viewModel.onQueryChange(spoken)
        }
    }

    val suggestions = remember(state.query, recentSearches, cachedPool) {
        val q = state.query.trim().lowercase()
        if (q.length < 1) emptyList()
        else {
            val fromRecent = recentSearches.filter { it.lowercase().contains(q) }
            val fromTitles = cachedPool.map { it.displayTitle }.distinct().filter { it.lowercase().contains(q) }
            (fromRecent + fromTitles).distinct().take(8)
        }
    }
    var selectedGenre by remember { mutableStateOf<String?>(null) }
    var minYear by remember { mutableIntStateOf(0) }
    var showKeyboard by remember { mutableStateOf(true) }
    var keyboardDigits by remember { mutableStateOf(false) }

    val availableGenres = remember(state.results) {
        state.results
            .flatMap { it.genres }
            .map { it.trim() }
            .filter { it.isNotBlank() }
            .distinct()
            .take(12)
    }
    LaunchedEffect(availableGenres) {
        if (selectedGenre != null && selectedGenre !in availableGenres) selectedGenre = null
    }

    LaunchedEffect(state.hasSearched, state.isLoading, state.query) {
        if (state.hasSearched && !state.isLoading && state.query.trim().length >= 2) {
            onRecordSearch(state.query.trim())
        }
    }

    val filteredResults = remember(state.results, localPreset, isKidsMode, selectedGenre, minYear) {
        state.results.filter { item ->
            val kidsOk = !isKidsMode || item.isKidsFriendly
            val presetOk = when (localPreset) {
                SearchLocalPreset.ALL -> true
                SearchLocalPreset.HIGH_RATING -> item.numericRating >= 8.0
                SearchLocalPreset.DUBBED -> item.effectiveHasDubbed
                SearchLocalPreset.SUBTITLED -> item.effectiveHasSubtitle
                SearchLocalPreset.RECENT -> item.numericYear >= 2023
            }
            val genreOk = selectedGenre == null || item.genres.any { it.trim() == selectedGenre }
            val yearOk = minYear <= 0 || item.numericYear == 0 || item.numericYear >= minYear
            kidsOk && presetOk && genreOk && yearOk
        }
    }

    val surprisePool = remember(cachedPool, isKidsMode) {
        val base = if (isKidsMode) cachedPool.filter { it.isKidsFriendly } else cachedPool
        val topRated = base.filter { it.numericRating >= 7.0 }
        if (topRated.isNotEmpty()) topRated else base
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.background)
            .padding(if (isTv) 24.dp else 0.dp)
    ) {
        if (!isTv) {
            Text(
                text = stringResource(R.string.nav_search),
                style = MaterialTheme.typography.headlineSmall,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Bold,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 14.dp)
            )
        } else {
            Spacer(Modifier.height(20.dp))
        }

        OutlinedTextField(
            value = state.query,
            onValueChange = { viewModel.onQueryChange(it) },
            placeholder = {
                Text(
                    text = stringResource(R.string.search_placeholder),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            },
            leadingIcon = if (isTv) {
                {
                    Surface(
                        color = MaterialTheme.colorScheme.primary,
                        shape = RoundedCornerShape(10.dp),
                        modifier = Modifier.size(40.dp)
                    ) {
                        Box(contentAlignment = Alignment.Center) {
                            Icon(
                                imageVector = Icons.Rounded.Search,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.onPrimary,
                                modifier = Modifier.size(22.dp)
                            )
                        }
                    }
                }
            } else {
                {
                    Icon(
                        imageVector = Icons.Rounded.Search,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary
                    )
                }
            },
            trailingIcon = {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    IconButton(
                        onClick = {
                            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "fa-IR")
                                putExtra(RecognizerIntent.EXTRA_PROMPT, "جستجو")
                            }
                            try {
                                speechLauncher.launch(intent)
                            } catch (_: Exception) { }
                        },
                        modifier = Modifier.testTag("search_voice_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Mic,
                            contentDescription = "جستجوی صوتی",
                            tint = MaterialTheme.colorScheme.primary
                        )
                    }
                    if (state.query.isNotEmpty()) {
                        IconButton(
                            onClick = { viewModel.onQueryChange("") },
                            modifier = Modifier.testTag("search_clear_button")
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Close,
                                contentDescription = stringResource(R.string.action_clear),
                                tint = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            },
            singleLine = true,
            shape = RoundedCornerShape(14.dp),
            textStyle = MaterialTheme.typography.bodyLarge.copy(
                color = MaterialTheme.colorScheme.onBackground
            ),
            colors = OutlinedTextFieldDefaults.colors(
                focusedContainerColor = MaterialTheme.colorScheme.surface,
                unfocusedContainerColor = MaterialTheme.colorScheme.surface,
                focusedBorderColor = MaterialTheme.colorScheme.primary,
                unfocusedBorderColor = MaterialTheme.colorScheme.outlineVariant,
                cursorColor = MaterialTheme.colorScheme.primary
            ),
            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
            keyboardActions = KeyboardActions(onSearch = {
                if (state.query.trim().length >= 2) onRecordSearch(state.query.trim())
                focusManager.clearFocus()
            }),
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = if (isTv) 0.dp else 16.dp)
                .height(if (isTv) 64.dp else 52.dp)
                .onFocusChanged { if (it.isFocused && isTv) showKeyboard = true }
                .testTag("search_input_field")
        )

        // Live suggestions (recent searches + matching titles) while typing
        if (suggestions.isNotEmpty() && state.query.trim().isNotEmpty()) {
            Surface(
                shape = CardShape,
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = if (isTv) 0.dp else 16.dp)
            ) {
                Column(modifier = Modifier.padding(vertical = 4.dp)) {
                    suggestions.forEach { suggestion ->
                        Surface(
                            onClick = { viewModel.onQueryChange(suggestion) },
                            color = MaterialTheme.colorScheme.surface,
                            modifier = Modifier
                                .fillMaxWidth()
                                .tvFocusBorder(RoundedCornerShape(8.dp))
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(horizontal = 16.dp, vertical = if (isTv) 12.dp else 8.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Search,
                                    contentDescription = null,
                                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                    modifier = Modifier.size(18.dp)
                                )
                                Text(
                                    text = suggestion,
                                    style = if (isTv) MaterialTheme.typography.titleMedium
                                    else MaterialTheme.typography.bodyMedium,
                                    color = MaterialTheme.colorScheme.onSurface
                                )
                            }
                        }
                    }
                }
            }
            Spacer(Modifier.height(8.dp))
        }

        Spacer(Modifier.height(10.dp))

        // Filter row: All / Movies / Series
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            val filters = listOf(
                SearchTypeFilter.ALL to stringResource(R.string.search_filter_all),
                SearchTypeFilter.MOVIE to stringResource(R.string.search_filter_movies),
                SearchTypeFilter.SERIES to stringResource(R.string.search_filter_series)
            )
            filters.forEach { (filter, label) ->
                val selected = state.filter == filter
                Surface(
                    onClick = { viewModel.onFilterChange(filter) },
                    shape = RoundedCornerShape(12.dp),
                    color = if (selected) MaterialTheme.colorScheme.primary
                    else MaterialTheme.colorScheme.surface,
                    border = if (selected) null
                    else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    modifier = Modifier
                        .height(38.dp)
                        .testTag("search_filter_${filter.name.lowercase()}")
                ) {
                    Box(
                        contentAlignment = Alignment.Center,
                        modifier = Modifier.padding(horizontal = 16.dp)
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
        }

        Spacer(Modifier.height(8.dp))

        // Local Discovery Quick Presets (zero extra API calls) — hidden on TV where
        // the on-screen keyboard needs the vertical space (Kelaket-style search).
        val presets = listOf(
            SearchLocalPreset.ALL to stringResource(R.string.search_preset_all),
            SearchLocalPreset.HIGH_RATING to stringResource(R.string.search_preset_high_rating),
            SearchLocalPreset.DUBBED to stringResource(R.string.search_preset_dubbed),
            SearchLocalPreset.SUBTITLED to stringResource(R.string.search_preset_subtitled),
            SearchLocalPreset.RECENT to stringResource(R.string.search_preset_recent)
        )
        if (!isTv)
        LazyRow(
            contentPadding = PaddingValues(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            modifier = Modifier
                .fillMaxWidth()
                .testTag("search_local_presets_row")
        ) {
            items(presets, key = { it.first.name }) { (preset, label) ->
                val selected = localPreset == preset
                Surface(
                    onClick = { localPreset = preset },
                    shape = RoundedCornerShape(10.dp),
                    color = if (selected) MaterialTheme.colorScheme.primaryContainer
                    else MaterialTheme.colorScheme.surface,
                    border = BorderStroke(
                        1.dp,
                        if (selected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.outlineVariant
                    ),
                    modifier = Modifier
                        .height(34.dp)
                        .testTag("search_preset_${preset.name.lowercase()}")
                ) {
                    Box(
                        contentAlignment = Alignment.Center,
                        modifier = Modifier.padding(horizontal = 12.dp)
                    ) {
                        Text(
                            text = label,
                            style = MaterialTheme.typography.labelSmall,
                            color = if (selected) MaterialTheme.colorScheme.primary
                            else MaterialTheme.colorScheme.onSurfaceVariant,
                            fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
                        )
                    }
                }
            }
        }

        if (!isTv && state.results.isNotEmpty()) {
            LazyRow(
                contentPadding = PaddingValues(horizontal = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("search_year_filter_row")
            ) {
                val yearFilters = listOf(
                    0 to "همه سال‌ها",
                    2020 to "2020+",
                    2015 to "2015+",
                    2010 to "2010+"
                )
                items(yearFilters, key = { "year_${it.first}" }) { (year, label) ->
                    val selected = minYear == year
                    Surface(
                        onClick = { minYear = year },
                        shape = RoundedCornerShape(9.dp),
                        color = if (selected) MaterialTheme.colorScheme.primary
                        else MaterialTheme.colorScheme.surface,
                        border = if (selected) null
                        else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                        modifier = Modifier.height(32.dp)
                    ) {
                        Box(
                            contentAlignment = Alignment.Center,
                            modifier = Modifier.padding(horizontal = 10.dp)
                        ) {
                            Text(
                                text = label,
                                style = MaterialTheme.typography.labelSmall,
                                color = if (selected) MaterialTheme.colorScheme.onPrimary
                                else MaterialTheme.colorScheme.onSurfaceVariant,
                                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
                            )
                        }
                    }
                }
            }

            if (availableGenres.isNotEmpty()) {
                Spacer(Modifier.height(6.dp))
                LazyRow(
                    contentPadding = PaddingValues(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("search_genre_filter_row")
                ) {
                    items(availableGenres, key = { "genre_$it" }) { genre ->
                        val selected = selectedGenre == genre
                        Surface(
                            onClick = { selectedGenre = if (selected) null else genre },
                            shape = RoundedCornerShape(9.dp),
                            color = if (selected) MaterialTheme.colorScheme.primaryContainer
                            else MaterialTheme.colorScheme.surface,
                            border = BorderStroke(
                                1.dp,
                                if (selected) MaterialTheme.colorScheme.primary
                                else MaterialTheme.colorScheme.outlineVariant
                            ),
                            modifier = Modifier.height(32.dp)
                        ) {
                            Box(
                                contentAlignment = Alignment.Center,
                                modifier = Modifier.padding(horizontal = 10.dp)
                            ) {
                                Text(
                                    text = genre,
                                    style = MaterialTheme.typography.labelSmall,
                                    color = if (selected) MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
                                )
                            }
                        }
                    }
                }
            }
        }

        Spacer(Modifier.height(10.dp))

        BoxWithConstraints(modifier = Modifier.weight(1f).fillMaxWidth()) {
            val columns = when {
                maxWidth >= 1400.dp -> 6
                maxWidth >= 840.dp -> 5
                maxWidth >= 600.dp -> 4
                else -> 3
            }

            when {
                state.isLoading -> {
                    PosterGridSkeleton(columns = columns, rows = 3)
                }
                state.errorMessage != null -> {
                    ErrorStateView(
                        message = state.errorMessage!!,
                        onRetry = { viewModel.retry() }
                    )
                }
                !state.hasSearched -> {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .verticalScroll(rememberScrollState())
                            .padding(horizontal = 16.dp, vertical = 6.dp),
                        verticalArrangement = Arrangement.spacedBy(18.dp)
                    ) {
                        // Surprise Me ("شانسی چی ببینم؟") Card using already-loaded titles
                        if (surprisePool.isNotEmpty()) {
                            Surface(
                                shape = CardShape,
                                border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.55f)),
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .testTag("search_surprise_card")
                            ) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(
                                            Brush.horizontalGradient(
                                                listOf(
                                                    MaterialTheme.colorScheme.primaryContainer,
                                                    MaterialTheme.colorScheme.surface
                                                )
                                            )
                                        )
                                        .padding(16.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Column(
                                        modifier = Modifier.weight(1f).padding(end = 10.dp),
                                        verticalArrangement = Arrangement.spacedBy(4.dp)
                                    ) {
                                        Text(
                                            text = stringResource(R.string.search_surprise_title),
                                            style = MaterialTheme.typography.titleMedium,
                                            color = MaterialTheme.colorScheme.onSurface,
                                            fontWeight = FontWeight.Bold
                                        )
                                        Text(
                                            text = stringResource(R.string.search_surprise_subtitle),
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                    Button(
                                        onClick = {
                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                            surprisePool.randomOrNull()?.let { onTitleClick(it) }
                                        },
                                        shape = RoundedCornerShape(12.dp),
                                        colors = ButtonDefaults.buttonColors(
                                            containerColor = MaterialTheme.colorScheme.primary,
                                            contentColor = MaterialTheme.colorScheme.onPrimary
                                        ),
                                        contentPadding = PaddingValues(horizontal = 14.dp, vertical = 10.dp),
                                        modifier = Modifier.testTag("search_surprise_button")
                                    ) {
                                        Icon(
                                            imageVector = Icons.Rounded.Casino,
                                            contentDescription = null,
                                            modifier = Modifier.size(18.dp)
                                        )
                                        Spacer(Modifier.width(6.dp))
                                        Text(
                                            text = stringResource(R.string.search_surprise_button),
                                            style = MaterialTheme.typography.labelMedium,
                                            fontWeight = FontWeight.Bold
                                        )
                                    }
                                }
                            }
                        }

                        if (recentSearches.isNotEmpty()) {
                            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        text = stringResource(R.string.recent_searches_title),
                                        style = MaterialTheme.typography.titleSmall,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                    TextButton(
                                        onClick = onClearRecentSearches,
                                        modifier = Modifier.testTag("clear_recent_searches_button")
                                    ) {
                                        Text(
                                            text = stringResource(R.string.recent_searches_clear),
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.primary
                                        )
                                    }
                                }

                                FlowRow(
                                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    recentSearches.forEach { term ->
                                        Surface(
                                            color = MaterialTheme.colorScheme.surface,
                                            shape = RoundedCornerShape(10.dp),
                                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant)
                                        ) {
                                            Row(
                                                modifier = Modifier
                                                    .clickable { viewModel.onQueryChange(term) }
                                                    .padding(start = 10.dp, end = 6.dp, top = 8.dp, bottom = 8.dp),
                                                verticalAlignment = Alignment.CenterVertically,
                                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                                            ) {
                                                Icon(
                                                    imageVector = Icons.Rounded.History,
                                                    contentDescription = null,
                                                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                                    modifier = Modifier.size(16.dp)
                                                )
                                                Text(
                                                    text = term,
                                                    style = MaterialTheme.typography.labelMedium,
                                                    color = MaterialTheme.colorScheme.onSurface
                                                )
                                                Icon(
                                                    imageVector = Icons.Rounded.Close,
                                                    contentDescription = stringResource(R.string.action_clear),
                                                    tint = MaterialTheme.colorScheme.onSurfaceVariant,
                                                    modifier = Modifier
                                                        .size(16.dp)
                                                        .clickable { onRemoveRecentSearch(term) }
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        } else if (surprisePool.isEmpty()) {
                            EmptyStateView(
                                icon = Icons.Rounded.Search,
                                title = stringResource(R.string.search_idle_title),
                                subtitle = stringResource(R.string.search_idle_subtitle)
                            )
                        }
                    }
                }
                filteredResults.isEmpty() -> {
                    EmptyStateView(
                        icon = Icons.Rounded.SearchOff,
                        title = stringResource(R.string.search_empty_title),
                        subtitle = if (isKidsMode) stringResource(R.string.kids_mode_empty_subtitle)
                        else stringResource(R.string.search_empty_subtitle),
                        actionLabel = if (localPreset != SearchLocalPreset.ALL) stringResource(R.string.filter_reset) else null,
                        onAction = if (localPreset != SearchLocalPreset.ALL) {
                            { localPreset = SearchLocalPreset.ALL }
                        } else null
                    )
                }
                else -> {
                    LazyVerticalGrid(
                        columns = GridCells.Fixed(columns),
                        contentPadding = PaddingValues(
                            start = 16.dp,
                            end = 16.dp,
                            top = 4.dp,
                            bottom = 28.dp
                        ),
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                        verticalArrangement = Arrangement.spacedBy(18.dp),
                        modifier = Modifier
                            .fillMaxSize()
                            .testTag("search_results_grid")
                    ) {
                        items(items = filteredResults, key = { it.detailKey }) { item ->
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

        // Kelaket-style on-screen Persian keyboard for D-pad-only remotes.
        if (isTv && showKeyboard) {
            Spacer(Modifier.height(12.dp))
            PersianTvKeyboard(
                digits = keyboardDigits,
                onToggleDigits = { keyboardDigits = !keyboardDigits },
                onKey = { key -> viewModel.onQueryChange(state.query + key) },
                onBackspace = { viewModel.onQueryChange(state.query.dropLast(1)) },
                onSpace = { viewModel.onQueryChange(state.query + " ") },
                onSearch = {
                    if (state.query.trim().length >= 2) onRecordSearch(state.query.trim())
                    showKeyboard = false
                    focusManager.clearFocus()
                },
                onClose = { showKeyboard = false }
            )
        }
    }
}

private val PersianKeyboardRows = listOf(
    listOf("ض", "ص", "ث", "ق", "ف", "غ", "ع", "ه", "خ", "ح", "ج", "چ"),
    listOf("ش", "س", "ی", "ب", "ل", "ا", "ت", "ن", "م", "ک"),
    listOf("گ", "ظ", "ط", "ز", "ر", "ذ", "د", "پ", "و")
)

private val PersianDigitKeys = listOf("۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹", "۰")

@Composable
private fun PersianTvKeyboard(
    digits: Boolean,
    onToggleDigits: () -> Unit,
    onKey: (String) -> Unit,
    onBackspace: () -> Unit,
    onSpace: () -> Unit,
    onSearch: () -> Unit,
    onClose: () -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = RoundedCornerShape(16.dp),
        modifier = Modifier
            .fillMaxWidth()
            .testTag("tv_persian_keyboard")
    ) {
        Column(
            modifier = Modifier.padding(10.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            if (digits) {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    PersianDigitKeys.forEach { digit ->
                        PersianKey(
                            label = digit,
                            modifier = Modifier.weight(1f),
                            onClick = { onKey(digit) }
                        )
                    }
                }
            } else {
                PersianKeyboardRows.forEach { rowKeys ->
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        rowKeys.forEach { label ->
                            PersianKey(
                                label = label,
                                modifier = Modifier.weight(1f),
                                onClick = { onKey(label) }
                            )
                        }
                    }
                }
            }
            Row(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                PersianKey(
                    label = if (digits) "حروف" else "۱۲۳",
                    modifier = Modifier.weight(1f),
                    onClick = onToggleDigits
                )
                PersianKey(
                    label = "⌫",
                    modifier = Modifier.weight(1f),
                    onClick = onBackspace
                )
                PersianKey(
                    label = "SPACE",
                    modifier = Modifier.weight(3f),
                    onClick = onSpace
                )
                PersianKey(
                    label = "جستجو",
                    modifier = Modifier.weight(1.4f),
                    highlight = true,
                    onClick = onSearch
                )
                PersianKey(
                    label = "بستن",
                    modifier = Modifier.weight(1f),
                    onClick = onClose
                )
            }
        }
    }
}

@Composable
private fun RowScope.PersianKey(
    label: String,
    modifier: Modifier = Modifier,
    highlight: Boolean = false,
    onClick: () -> Unit
) {
    val shape = RoundedCornerShape(10.dp)
    Surface(
        onClick = onClick,
        shape = shape,
        color = if (highlight) MaterialTheme.colorScheme.primary
        else MaterialTheme.colorScheme.surfaceVariant,
        modifier = modifier
            .height(50.dp)
            .tvFocusBorder(shape)
            .testTag("tv_key_$label")
    ) {
        Box(contentAlignment = Alignment.Center) {
            Text(
                text = label,
                style = MaterialTheme.typography.titleMedium,
                color = if (highlight) MaterialTheme.colorScheme.onPrimary
                else MaterialTheme.colorScheme.onSurface,
                fontWeight = FontWeight.SemiBold
            )
        }
    }
}
