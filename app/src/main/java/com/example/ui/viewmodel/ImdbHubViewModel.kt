package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.model.ImdbBoxOfficeItem
import com.example.data.model.ImdbCalendarGroup
import com.example.data.model.ImdbHubTab
import com.example.data.model.ImdbNewsItem
import com.example.data.model.UiState
import com.example.data.repository.ImdbRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class ImdbHubUiState(
    val selectedTab: ImdbHubTab = ImdbHubTab.BOX_OFFICE,
    val boxOfficeState: UiState<List<ImdbBoxOfficeItem>> = UiState.Loading,
    val calendarState: UiState<List<ImdbCalendarGroup>> = UiState.Loading,
    val newsState: UiState<List<ImdbNewsItem>> = UiState.Loading,
    val isRefreshing: Boolean = false
)

class ImdbHubViewModel(
    private val repository: ImdbRepository,
    initialTab: ImdbHubTab = ImdbHubTab.BOX_OFFICE
) : ViewModel() {

    private val _state = MutableStateFlow(ImdbHubUiState(selectedTab = initialTab))
    val state: StateFlow<ImdbHubUiState> = _state.asStateFlow()

    private var boxOfficeLoaded = false
    private var calendarLoaded = false
    private var newsLoaded = false

    init {
        ensureTabLoaded(initialTab)
    }

    fun selectTab(tab: ImdbHubTab) {
        if (_state.value.selectedTab != tab) {
            _state.update { it.copy(selectedTab = tab) }
        }
        ensureTabLoaded(tab)
    }

    fun refreshCurrentTab() {
        val tab = _state.value.selectedTab
        loadTab(tab, forceRefresh = true, asPullRefresh = true)
    }

    fun retryCurrentTab() {
        val tab = _state.value.selectedTab
        loadTab(tab, forceRefresh = true, asPullRefresh = false)
    }

    private fun ensureTabLoaded(tab: ImdbHubTab) {
        when (tab) {
            ImdbHubTab.BOX_OFFICE -> if (!boxOfficeLoaded) loadTab(tab, forceRefresh = false, asPullRefresh = false)
            ImdbHubTab.CALENDAR -> if (!calendarLoaded) loadTab(tab, forceRefresh = false, asPullRefresh = false)
            ImdbHubTab.NEWS -> if (!newsLoaded) loadTab(tab, forceRefresh = false, asPullRefresh = false)
        }
    }

    private fun loadTab(tab: ImdbHubTab, forceRefresh: Boolean, asPullRefresh: Boolean) {
        viewModelScope.launch {
            if (asPullRefresh) {
                _state.update { it.copy(isRefreshing = true) }
            } else {
                _state.update { current ->
                    when (tab) {
                        ImdbHubTab.BOX_OFFICE -> current.copy(boxOfficeState = UiState.Loading)
                        ImdbHubTab.CALENDAR -> current.copy(calendarState = UiState.Loading)
                        ImdbHubTab.NEWS -> current.copy(newsState = UiState.Loading)
                    }
                }
            }

            when (tab) {
                ImdbHubTab.BOX_OFFICE -> {
                    repository.fetchBoxOffice(forceRefresh)
                        .onSuccess { list ->
                            boxOfficeLoaded = true
                            _state.update {
                                it.copy(
                                    boxOfficeState = if (list.isEmpty()) UiState.Empty else UiState.Success(list),
                                    isRefreshing = false
                                )
                            }
                        }
                        .onFailure { err ->
                            _state.update {
                                it.copy(
                                    boxOfficeState = UiState.Error(err.message ?: "خطا در دریافت باکس آفیس"),
                                    isRefreshing = false
                                )
                            }
                        }
                }

                ImdbHubTab.CALENDAR -> {
                    repository.fetchCalendar(forceRefresh)
                        .onSuccess { groups ->
                            calendarLoaded = true
                            _state.update {
                                it.copy(
                                    calendarState = if (groups.isEmpty()) UiState.Empty else UiState.Success(groups),
                                    isRefreshing = false
                                )
                            }
                        }
                        .onFailure { err ->
                            _state.update {
                                it.copy(
                                    calendarState = UiState.Error(err.message ?: "خطا در دریافت تاریخ انتشار"),
                                    isRefreshing = false
                                )
                            }
                        }
                }

                ImdbHubTab.NEWS -> {
                    repository.fetchMovieNews(forceRefresh)
                        .onSuccess { items ->
                            newsLoaded = true
                            _state.update {
                                it.copy(
                                    newsState = if (items.isEmpty()) UiState.Empty else UiState.Success(items),
                                    isRefreshing = false
                                )
                            }
                        }
                        .onFailure { err ->
                            _state.update {
                                it.copy(
                                    newsState = UiState.Error(err.message ?: "خطا در دریافت اخبار سینما"),
                                    isRefreshing = false
                                )
                            }
                        }
                }
            }
        }
    }
}
