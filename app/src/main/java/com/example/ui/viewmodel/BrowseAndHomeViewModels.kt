package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.example.data.model.Genre
import com.example.data.model.HomeFeed
import com.example.data.model.MediaTitle
import com.example.data.model.UiState
import com.example.data.repository.FilmCaseRepository
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

class HomeViewModel(
    private val repository: FilmCaseRepository
) : ViewModel() {

    private val _uiState = MutableStateFlow<UiState<HomeFeed>>(UiState.Loading)
    val uiState: StateFlow<UiState<HomeFeed>> = _uiState.asStateFlow()

    private val _liveSearchQuery = MutableStateFlow("")
    val liveSearchQuery: StateFlow<String> = _liveSearchQuery.asStateFlow()

    private val _liveSearchResults = MutableStateFlow<List<MediaTitle>>(emptyList())
    val liveSearchResults: StateFlow<List<MediaTitle>> = _liveSearchResults.asStateFlow()

    private val _isLiveSearching = MutableStateFlow(false)
    val isLiveSearching: StateFlow<Boolean> = _isLiveSearching.asStateFlow()

    private var liveSearchJob: Job? = null

    init {
        loadHome()
    }

    fun loadHome() {
        viewModelScope.launch {
            _uiState.value = UiState.Loading
            repository.fetchHome()
                .onSuccess { feed ->
                    _uiState.value = if (feed.isEmpty) UiState.Empty else UiState.Success(feed)
                    if (_liveSearchQuery.value.isNotBlank()) {
                        onLiveSearchQueryChange(_liveSearchQuery.value)
                    }
                }
                .onFailure { error ->
                    _uiState.value = UiState.Error(error.message ?: "خطا در بارگذاری صفحه اصلی")
                }
        }
    }

    fun onLiveSearchQueryChange(query: String) {
        _liveSearchQuery.value = query
        liveSearchJob?.cancel()

        val trimmed = query.trim()
        if (trimmed.isEmpty()) {
            _liveSearchResults.value = emptyList()
            _isLiveSearching.value = false
            return
        }

        // 1. Instant zero-latency filtering across Home feed + cached catalog
        val localMatches = filterLocalTitles(trimmed)
        _liveSearchResults.value = localMatches

        // 2. Debounced real API search to catch titles not yet loaded in Home feed
        liveSearchJob = viewModelScope.launch {
            delay(320L)
            _isLiveSearching.value = true
            repository.fetchTitles(search = trimmed, page = 1)
                .onSuccess { paginated ->
                    val apiFiltered = filterTitles(paginated.items, trimmed)
                    val merged = mergeAndRankMatches(
                        primary = apiFiltered,
                        secondary = filterLocalTitles(trimmed),
                        query = trimmed
                    )
                    _liveSearchResults.value = merged
                }
                .onFailure {
                    // Keep instant local matches visible if server call fails
                    _liveSearchResults.value = filterLocalTitles(trimmed)
                }
            _isLiveSearching.value = false
        }
    }

    fun clearLiveSearch() {
        onLiveSearchQueryChange("")
    }

    private fun filterLocalTitles(query: String): List<MediaTitle> {
        val feedTitles = (uiState.value as? UiState.Success<HomeFeed>)?.data?.let { feed ->
            feed.banners + feed.rows.flatMap { it.items }
        }.orEmpty()
        val combinedPool = (feedTitles + repository.getAllCachedTitles()).distinctBy { it.detailKey }
        return mergeAndRankMatches(
            primary = filterTitles(combinedPool, query),
            secondary = emptyList(),
            query = query
        )
    }

    private fun filterTitles(pool: List<MediaTitle>, query: String): List<MediaTitle> {
        val q = query.trim().lowercase()
        if (q.isEmpty()) return emptyList()
        return pool.filter { title ->
            title.displayTitle.lowercase().contains(q) ||
                title.titleFa?.lowercase()?.contains(q) == true ||
                title.titleEn?.lowercase()?.contains(q) == true ||
                title.slug?.lowercase()?.contains(q) == true ||
                title.year?.contains(q) == true ||
                title.country?.lowercase()?.contains(q) == true ||
                title.genres.any { it.lowercase().contains(q) } ||
                title.cast.any { it.name.lowercase().contains(q) }
        }
    }

    private fun mergeAndRankMatches(
        primary: List<MediaTitle>,
        secondary: List<MediaTitle>,
        query: String
    ): List<MediaTitle> {
        val q = query.trim().lowercase()
        return (primary + secondary)
            .distinctBy { it.detailKey }
            .sortedWith(
                compareByDescending<MediaTitle> {
                    it.displayTitle.lowercase().startsWith(q) ||
                        it.titleEn?.lowercase()?.startsWith(q) == true
                }.thenByDescending { it.numericRating }
            )
    }
}

enum class BrowseSortOption(val apiValue: String?) {
    DEFAULT(null),
    RATING_DESC("rating"),
    YEAR_DESC("year"),
    TITLE_ASC("title")
}

enum class AudioLanguageFilter(val apiValue: String?) {
    ALL(null),
    DUBBED("dubbed"),
    SUBTITLED("subtitled")
}

enum class YearRangeFilter {
    ALL,
    SINCE_2024,
    SINCE_2020,
    SINCE_2010,
    BEFORE_2010
}

enum class BrowseViewMode {
    GRID_3,
    GRID_2,
    LIST
}

enum class BrowseCollectionPreset {
    NONE,
    MASTERPIECES,
    NEW_RELEASES,
    DUBBED_PICKS,
    UNDER_2_HOURS
}

data class BrowseUiState(
    val genres: List<Genre> = emptyList(),
    val selectedGenre: Genre? = null,
    val rawItems: List<MediaTitle> = emptyList(),
    val items: List<MediaTitle> = emptyList(),
    val isInitialLoading: Boolean = true,
    val isRefreshing: Boolean = false,
    val isLoadingMore: Boolean = false,
    val hasMore: Boolean = false,
    val currentPage: Int = 1,
    val nextPageUrl: String? = null,
    val errorMessage: String? = null,
    val sortOption: BrowseSortOption = BrowseSortOption.DEFAULT,
    val audioFilter: AudioLanguageFilter = AudioLanguageFilter.ALL,
    val minRating: Double = 0.0,
    val yearFilter: YearRangeFilter = YearRangeFilter.ALL,
    val viewMode: BrowseViewMode = BrowseViewMode.GRID_3,
    val inlineQuery: String = "",
    val selectedCountry: String? = null,
    val availableCountries: List<String> = emptyList(),
    val collectionPreset: BrowseCollectionPreset = BrowseCollectionPreset.NONE
) {
    val activeFilterCount: Int
        get() {
            var count = 0
            if (audioFilter != AudioLanguageFilter.ALL) count++
            if (minRating > 0.0) count++
            if (yearFilter != YearRangeFilter.ALL) count++
            if (selectedCountry != null) count++
            if (collectionPreset != BrowseCollectionPreset.NONE) count++
            return count
        }

    val hasAnyFilterOrQuery: Boolean
        get() = selectedGenre != null || activeFilterCount > 0 || inlineQuery.isNotBlank()
}

class BrowseViewModel(
    private val repository: FilmCaseRepository,
    private val contentType: String
) : ViewModel() {

    private val _state = MutableStateFlow(BrowseUiState())
    val state: StateFlow<BrowseUiState> = _state.asStateFlow()

    private var loadJob: Job? = null

    init {
        loadGenres()
        loadFirstPage()
    }

    private fun loadGenres(forceRefresh: Boolean = false) {
        viewModelScope.launch {
            repository.fetchGenres(forceRefresh = forceRefresh).onSuccess { genres ->
                _state.update { it.copy(genres = genres) }
            }
        }
    }

    fun selectGenre(genre: Genre?) {
        if (_state.value.selectedGenre?.id == genre?.id) return
        _state.update { it.copy(selectedGenre = genre) }
        loadFirstPage()
    }

    fun selectSort(option: BrowseSortOption) {
        if (_state.value.sortOption == option) return
        _state.update { current ->
            val updated = current.copy(sortOption = option)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
        loadFirstPage(showSkeleton = false)
    }

    fun selectAudioFilter(filter: AudioLanguageFilter) {
        if (_state.value.audioFilter == filter) return
        _state.update { current ->
            val updated = current.copy(audioFilter = filter)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
        loadFirstPage(showSkeleton = false)
    }

    fun onInlineQueryChange(query: String) {
        _state.update { current ->
            val updated = current.copy(inlineQuery = query)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
    }

    fun selectCountry(country: String?) {
        val next = if (_state.value.selectedCountry == country) null else country
        _state.update { current ->
            val updated = current.copy(selectedCountry = next)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
    }

    fun selectCollectionPreset(preset: BrowseCollectionPreset) {
        val next = if (_state.value.collectionPreset == preset) BrowseCollectionPreset.NONE else preset
        _state.update { current ->
            val updated = current.copy(collectionPreset = next)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
    }

    fun clearMinRating() {
        _state.update { current ->
            val updated = current.copy(minRating = 0.0)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
    }

    fun clearYearFilter() {
        _state.update { current ->
            val updated = current.copy(yearFilter = YearRangeFilter.ALL)
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
    }

    fun applyAdvancedFilters(
        audioFilter: AudioLanguageFilter,
        minRating: Double,
        yearFilter: YearRangeFilter
    ) {
        val audioChanged = _state.value.audioFilter != audioFilter
        _state.update { current ->
            val updated = current.copy(
                audioFilter = audioFilter,
                minRating = minRating,
                yearFilter = yearFilter
            )
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
        if (audioChanged) {
            loadFirstPage(showSkeleton = false)
        }
    }

    fun resetFilters() {
        val needsReload = _state.value.selectedGenre != null ||
            _state.value.audioFilter != AudioLanguageFilter.ALL ||
            _state.value.sortOption != BrowseSortOption.DEFAULT
        _state.update { current ->
            val updated = current.copy(
                selectedGenre = null,
                audioFilter = AudioLanguageFilter.ALL,
                minRating = 0.0,
                yearFilter = YearRangeFilter.ALL,
                sortOption = BrowseSortOption.DEFAULT,
                inlineQuery = "",
                selectedCountry = null,
                collectionPreset = BrowseCollectionPreset.NONE
            )
            updated.copy(items = applyLocalFiltersAndSort(updated))
        }
        if (needsReload) {
            loadFirstPage()
        }
    }

    fun toggleViewMode() {
        _state.update {
            it.copy(
                viewMode = when (it.viewMode) {
                    BrowseViewMode.GRID_3 -> BrowseViewMode.GRID_2
                    BrowseViewMode.GRID_2 -> BrowseViewMode.LIST
                    BrowseViewMode.LIST -> BrowseViewMode.GRID_3
                }
            )
        }
    }

    fun refresh() {
        loadGenres(forceRefresh = true)
        loadFirstPage(isPullRefresh = true)
    }

    fun retry() {
        if (_state.value.genres.isEmpty()) loadGenres()
        loadFirstPage()
    }

    fun loadFirstPage(showSkeleton: Boolean = true, isPullRefresh: Boolean = false) {
        loadJob?.cancel()
        val snapshot = _state.value
        loadJob = viewModelScope.launch {
            _state.update {
                it.copy(
                    isInitialLoading = showSkeleton && !isPullRefresh,
                    isRefreshing = isPullRefresh,
                    isLoadingMore = false,
                    errorMessage = null,
                    currentPage = 1,
                    nextPageUrl = null
                )
            }
            repository.fetchTitles(
                type = contentType,
                genre = snapshot.selectedGenre,
                sort = snapshot.sortOption.apiValue,
                audioFilter = snapshot.audioFilter.apiValue,
                page = 1
            ).onSuccess { paginated ->
                _state.update { current ->
                    val updated = current.copy(
                        rawItems = paginated.items,
                        availableCountries = extractTopCountries(paginated.items),
                        isInitialLoading = false,
                        isRefreshing = false,
                        hasMore = paginated.hasMore,
                        currentPage = paginated.currentPage,
                        nextPageUrl = paginated.nextPageUrl,
                        errorMessage = null
                    )
                    updated.copy(items = applyLocalFiltersAndSort(updated))
                }
            }.onFailure { err ->
                _state.update {
                    it.copy(
                        isInitialLoading = false,
                        isRefreshing = false,
                        errorMessage = err.message ?: "خطا در دریافت فهرست"
                    )
                }
            }
        }
    }

    fun loadNextPage() {
        val current = _state.value
        if (current.isInitialLoading || current.isRefreshing || current.isLoadingMore || !current.hasMore) return

        val nextPage = current.currentPage + 1
        _state.update { it.copy(isLoadingMore = true) }

        viewModelScope.launch {
            repository.fetchTitles(
                type = contentType,
                genre = current.selectedGenre,
                sort = current.sortOption.apiValue,
                audioFilter = current.audioFilter.apiValue,
                page = nextPage,
                nextPageUrl = current.nextPageUrl
            ).onSuccess { paginated ->
                _state.update { latest ->
                    val existingKeys = latest.rawItems.mapTo(mutableSetOf()) { it.detailKey }
                    val mergedRaw = latest.rawItems + paginated.items.filter { existingKeys.add(it.detailKey) }
                    val updated = latest.copy(
                        rawItems = mergedRaw,
                        availableCountries = extractTopCountries(mergedRaw),
                        isLoadingMore = false,
                        hasMore = paginated.hasMore && paginated.items.isNotEmpty(),
                        currentPage = paginated.currentPage,
                        nextPageUrl = paginated.nextPageUrl
                    )
                    updated.copy(items = applyLocalFiltersAndSort(updated))
                }
            }.onFailure {
                _state.update { it.copy(isLoadingMore = false) }
            }
        }
    }

    private fun extractTopCountries(items: List<MediaTitle>): List<String> {
        val freq = mutableMapOf<String, Int>()
        items.forEach { item ->
            item.country
                ?.split(",", "،", "/", "|", "-")
                ?.map { it.trim() }
                ?.filter { it.length >= 2 }
                ?.forEach { c ->
                    freq[c] = (freq[c] ?: 0) + 1
                }
        }
        return freq.entries
            .sortedByDescending { it.value }
            .take(10)
            .map { it.key }
    }

    private fun applyLocalFiltersAndSort(state: BrowseUiState): List<MediaTitle> {
        var result = state.rawItems

        // In-page quick search
        val q = state.inlineQuery.trim().lowercase()
        if (q.isNotEmpty()) {
            result = result.filter { title ->
                title.displayTitle.lowercase().contains(q) ||
                    title.titleEn?.lowercase()?.contains(q) == true ||
                    title.country?.lowercase()?.contains(q) == true ||
                    title.genres.any { it.lowercase().contains(q) } ||
                    title.cast.any { it.name.lowercase().contains(q) } ||
                    title.year?.contains(q) == true
            }
        }

        // Genre fallback filter if items carry genre metadata
        val activeGenre = state.selectedGenre
        if (activeGenre != null && result.any { it.genres.isNotEmpty() }) {
            val matched = result.filter { title ->
                title.genres.any { g ->
                    g.equals(activeGenre.name, ignoreCase = true) ||
                        (activeGenre.slug != null && g.equals(activeGenre.slug, ignoreCase = true)) ||
                        g.contains(activeGenre.name, ignoreCase = true)
                }
            }
            if (matched.isNotEmpty()) result = matched
        }

        // Country filter
        val country = state.selectedCountry
        if (!country.isNullOrBlank()) {
            result = result.filter { title ->
                title.country?.contains(country, ignoreCase = true) == true
            }
        }

        // Smart Collection preset filter
        result = when (state.collectionPreset) {
            BrowseCollectionPreset.NONE -> result
            BrowseCollectionPreset.MASTERPIECES -> result.filter { it.numericRating >= 7.8 }
                .sortedByDescending { it.numericRating }
            BrowseCollectionPreset.NEW_RELEASES -> result.filter { it.numericYear >= 2023 }
                .sortedByDescending { it.numericYear }
            BrowseCollectionPreset.DUBBED_PICKS -> result.filter { it.effectiveHasDubbed }
                .sortedByDescending { it.numericRating }
            BrowseCollectionPreset.UNDER_2_HOURS -> {
                val withDuration = result.filter { it.numericDurationMinutes in 1..119 }
                if (withDuration.isNotEmpty()) withDuration else result.filter { it.numericDurationMinutes == 0 }
            }
        }

        // Dubbed / Subtitled filter
        result = when (state.audioFilter) {
            AudioLanguageFilter.ALL -> result
            AudioLanguageFilter.DUBBED -> {
                val matched = result.filter { it.effectiveHasDubbed }
                if (matched.isNotEmpty() || result.any { it.effectiveHasDubbed || it.effectiveHasSubtitle }) {
                    matched
                } else {
                    result
                }
            }
            AudioLanguageFilter.SUBTITLED -> {
                val matched = result.filter { it.effectiveHasSubtitle }
                if (matched.isNotEmpty() || result.any { it.effectiveHasDubbed || it.effectiveHasSubtitle }) {
                    matched
                } else {
                    result
                }
            }
        }

        // Minimum rating filter
        if (state.minRating > 0.0) {
            result = result.filter { it.numericRating >= state.minRating }
        }

        // Year range filter
        result = when (state.yearFilter) {
            YearRangeFilter.ALL -> result
            YearRangeFilter.SINCE_2024 -> result.filter { it.numericYear >= 2024 }
            YearRangeFilter.SINCE_2020 -> result.filter { it.numericYear >= 2020 }
            YearRangeFilter.SINCE_2010 -> result.filter { it.numericYear >= 2010 }
            YearRangeFilter.BEFORE_2010 -> result.filter { it.numericYear in 1..2009 }
        }

        // Sort
        return when (state.sortOption) {
            BrowseSortOption.DEFAULT -> result
            BrowseSortOption.RATING_DESC -> result.sortedByDescending { it.numericRating }
            BrowseSortOption.YEAR_DESC -> result.sortedByDescending { it.numericYear }
            BrowseSortOption.TITLE_ASC -> result.sortedBy { it.displayTitle }
        }
    }
}

enum class SearchTypeFilter(val apiValue: String?) {
    ALL(null),
    MOVIE("movie"),
    SERIES("series")
}

data class SearchUiState(
    val query: String = "",
    val filter: SearchTypeFilter = SearchTypeFilter.ALL,
    val isLoading: Boolean = false,
    val hasSearched: Boolean = false,
    val results: List<MediaTitle> = emptyList(),
    val errorMessage: String? = null
)

class SearchViewModel(
    private val repository: FilmCaseRepository
) : ViewModel() {

    private val _state = MutableStateFlow(SearchUiState())
    val state: StateFlow<SearchUiState> = _state.asStateFlow()

    private var debounceJob: Job? = null

    fun onQueryChange(newQuery: String) {
        _state.update { it.copy(query = newQuery) }
        debounceJob?.cancel()

        val trimmed = newQuery.trim()
        if (trimmed.isEmpty()) {
            _state.update {
                it.copy(
                    isLoading = false,
                    hasSearched = false,
                    results = emptyList(),
                    errorMessage = null
                )
            }
            return
        }

        debounceJob = viewModelScope.launch {
            delay(400L)
            executeSearch(trimmed, _state.value.filter)
        }
    }

    fun onFilterChange(filter: SearchTypeFilter) {
        if (_state.value.filter == filter) return
        _state.update { it.copy(filter = filter) }
        val trimmed = _state.value.query.trim()
        if (trimmed.isNotEmpty()) {
            debounceJob?.cancel()
            debounceJob = viewModelScope.launch {
                executeSearch(trimmed, filter)
            }
        }
    }

    fun retry() {
        val trimmed = _state.value.query.trim()
        if (trimmed.isNotEmpty()) {
            debounceJob?.cancel()
            debounceJob = viewModelScope.launch {
                executeSearch(trimmed, _state.value.filter)
            }
        }
    }

    private suspend fun executeSearch(query: String, filter: SearchTypeFilter) {
        _state.update { it.copy(isLoading = true, errorMessage = null) }
        repository.fetchTitles(
            type = filter.apiValue,
            search = query,
            page = 1
        ).onSuccess { paginated ->
            val items = filterClientSideIfNeeded(paginated.items, query)
            _state.update {
                it.copy(
                    isLoading = false,
                    hasSearched = true,
                    results = items,
                    errorMessage = null
                )
            }
        }.onFailure { err ->
            _state.update {
                it.copy(
                    isLoading = false,
                    hasSearched = true,
                    errorMessage = err.message ?: "خطا در جستجو"
                )
            }
        }
    }

    private fun filterClientSideIfNeeded(items: List<MediaTitle>, query: String): List<MediaTitle> {
        if (items.isEmpty()) return items
        val normalized = query.trim().lowercase()
        return items.filter { title ->
            title.displayTitle.lowercase().contains(normalized) ||
                title.titleEn?.lowercase()?.contains(normalized) == true ||
                title.slug?.lowercase()?.contains(normalized) == true ||
                title.genres.any { it.lowercase().contains(normalized) } ||
                title.cast.any { it.name.lowercase().contains(normalized) }
        }
    }
}

class SimpleViewModelFactory<T : ViewModel>(
    private val creator: () -> T
) : ViewModelProvider.Factory {
    @Suppress("UNCHECKED_CAST")
    override fun <VM : ViewModel> create(modelClass: Class<VM>): VM = creator() as VM
}
