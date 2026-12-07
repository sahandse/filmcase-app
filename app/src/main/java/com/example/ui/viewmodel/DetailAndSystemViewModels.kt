package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.BuildConfig
import com.example.core.ApiConstants
import com.example.data.model.AppConfig
import com.example.data.model.MediaTitle
import com.example.data.model.RawApiResponse
import com.example.data.repository.FilmCaseRepository
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

sealed interface SplashUiState {
    data object Loading : SplashUiState
    data class ForceUpdate(val config: AppConfig) : SplashUiState
    data class Error(val message: String) : SplashUiState
    data object Ready : SplashUiState
}

class SplashViewModel(
    private val repository: FilmCaseRepository
) : ViewModel() {

    private val _uiState = MutableStateFlow<SplashUiState>(SplashUiState.Loading)
    val uiState: StateFlow<SplashUiState> = _uiState.asStateFlow()

    init {
        checkConfig()
    }

    fun checkConfig() {
        viewModelScope.launch {
            _uiState.value = SplashUiState.Loading
            val startedAt = System.currentTimeMillis()
            val result = repository.fetchAppConfig(forceRefresh = true)
            val elapsed = System.currentTimeMillis() - startedAt
            if (elapsed < 700L) {
                delay(700L - elapsed)
            }
            result.onSuccess { config ->
                if (requiresForceUpdate(config)) {
                    _uiState.value = SplashUiState.ForceUpdate(config)
                } else {
                    _uiState.value = SplashUiState.Ready
                }
            }.onFailure { err ->
                _uiState.value = SplashUiState.Error(
                    err.message ?: "خطا در دریافت تنظیمات اپلیکیشن"
                )
            }
        }
    }

    fun continueDespiteError() {
        _uiState.value = SplashUiState.Ready
    }

    private fun requiresForceUpdate(config: AppConfig): Boolean {
        if (config.forceUpdate) {
            val minCode = config.minVersionCode
            val minVer = config.minVersion
            return when {
                minCode != null -> BuildConfig.VERSION_CODE < minCode
                !minVer.isNullOrBlank() -> compareSemVer(BuildConfig.VERSION_NAME, minVer) < 0
                else -> true
            }
        }
        val minCode = config.minVersionCode
        if (minCode != null && BuildConfig.VERSION_CODE < minCode) return true
        val minVer = config.minVersion
        if (!minVer.isNullOrBlank() && compareSemVer(BuildConfig.VERSION_NAME, minVer) < 0) {
            return true
        }
        return false
    }

    private fun compareSemVer(current: String, required: String): Int {
        val cParts = current.split(".").map { it.filter(Char::isDigit).toIntOrNull() ?: 0 }
        val rParts = required.split(".").map { it.filter(Char::isDigit).toIntOrNull() ?: 0 }
        val maxLen = maxOf(cParts.size, rParts.size)
        for (i in 0 until maxLen) {
            val c = cParts.getOrElse(i) { 0 }
            val r = rParts.getOrElse(i) { 0 }
            if (c != r) return c.compareTo(r)
        }
        return 0
    }
}

data class DetailUiState(
    val title: MediaTitle? = null,
    val relatedTitles: List<MediaTitle> = emptyList(),
    val isEnriching: Boolean = false,
    val selectedSeasonIndex: Int = 0
)

class DetailViewModel(
    private val repository: FilmCaseRepository,
    private val titleKey: String
) : ViewModel() {

    private val _state = MutableStateFlow(DetailUiState())
    val state: StateFlow<DetailUiState> = _state.asStateFlow()

    init {
        loadDetail()
    }

    fun loadDetail() {
        val cached = repository.getCachedTitle(titleKey)
        if (cached == null) {
            _state.value = DetailUiState(title = null, isEnriching = false)
            return
        }
        _state.update { it.copy(title = cached, relatedTitles = cached.related, isEnriching = true) }
        viewModelScope.launch {
            val enriched = repository.fetchTitleDetail(cached)
            _state.update {
                it.copy(
                    title = enriched,
                    relatedTitles = enriched.related.ifEmpty { it.relatedTitles },
                    isEnriching = false,
                    selectedSeasonIndex = it.selectedSeasonIndex.coerceIn(
                        0,
                        (enriched.seasons.size - 1).coerceAtLeast(0)
                    )
                )
            }
            val related = repository.fetchRelatedTitles(enriched)
            if (related.isNotEmpty()) {
                _state.update { it.copy(relatedTitles = related) }
            }
        }
    }

    fun selectSeason(index: Int) {
        _state.update { it.copy(selectedSeasonIndex = index) }
    }
}

data class DebugUiState(
    val selectedEndpoint: String = ApiConstants.ENDPOINT_APP_CONFIG,
    val customPath: String = "",
    val isLoading: Boolean = false,
    val activeResponse: RawApiResponse? = null,
    val recordedResponses: Map<String, RawApiResponse> = emptyMap()
)

class DebugViewModel(
    private val repository: FilmCaseRepository
) : ViewModel() {

    private val _state = MutableStateFlow(DebugUiState())
    val state: StateFlow<DebugUiState> = _state.asStateFlow()

    init {
        viewModelScope.launch {
            repository.rawResponses.collect { map ->
                _state.update { current ->
                    current.copy(
                        recordedResponses = map,
                        activeResponse = map[current.selectedEndpoint] ?: current.activeResponse
                    )
                }
            }
        }
        selectEndpoint(ApiConstants.ENDPOINT_APP_CONFIG)
    }

    fun selectEndpoint(endpoint: String) {
        val existing = _state.value.recordedResponses[endpoint]
        _state.update {
            it.copy(
                selectedEndpoint = endpoint,
                activeResponse = existing
            )
        }
        if (existing == null) {
            fetchEndpoint(endpoint)
        }
    }

    fun updateCustomPath(value: String) {
        _state.update { it.copy(customPath = value) }
    }

    fun fetchCustomPath() {
        val path = _state.value.customPath.trim()
        if (path.isEmpty()) return
        val normalized = if (path.startsWith("/") || path.startsWith("http")) path else "/$path"
        _state.update { it.copy(selectedEndpoint = normalized) }
        fetchEndpoint(normalized)
    }

    fun refreshSelected() {
        fetchEndpoint(_state.value.selectedEndpoint)
    }

    fun clearCache(onDone: () -> Unit) {
        viewModelScope.launch {
            repository.clearCache()
            onDone()
        }
    }

    private fun fetchEndpoint(endpoint: String) {
        viewModelScope.launch {
            _state.update { it.copy(isLoading = true) }
            val response = repository.fetchRawForDebug(endpoint)
            _state.update {
                it.copy(
                    isLoading = false,
                    selectedEndpoint = endpoint,
                    activeResponse = response
                )
            }
        }
    }
}
