package com.example.ui.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.download.DownloadRepository
import com.example.data.model.DownloadEntry
import com.example.data.model.DownloadStatus
import com.example.data.model.PlaybackPayload
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

enum class DownloadListFilter {
    ALL,
    ACTIVE,
    COMPLETED
}

data class DownloadsUiState(
    val filter: DownloadListFilter = DownloadListFilter.ALL,
    val allEntries: List<DownloadEntry> = emptyList(),
    val filteredEntries: List<DownloadEntry> = emptyList(),
    val activeCount: Int = 0,
    val completedCount: Int = 0,
    val totalCompletedBytes: Long = 0L
)

class DownloadsViewModel(
    private val downloadRepository: DownloadRepository
) : ViewModel() {

    private val _filter = MutableStateFlow(DownloadListFilter.ALL)

    val state: StateFlow<DownloadsUiState> = combine(
        downloadRepository.downloads,
        _filter
    ) { entries, filter ->
        val active = entries.count {
            it.status == DownloadStatus.PENDING ||
                it.status == DownloadStatus.RUNNING ||
                it.status == DownloadStatus.PAUSED
        }
        val completed = entries.filter { it.status == DownloadStatus.COMPLETED }
        val filtered = when (filter) {
            DownloadListFilter.ALL -> entries
            DownloadListFilter.ACTIVE -> entries.filter {
                it.status != DownloadStatus.COMPLETED
            }
            DownloadListFilter.COMPLETED -> completed
        }
        DownloadsUiState(
            filter = filter,
            allEntries = entries,
            filteredEntries = filtered,
            activeCount = active,
            completedCount = completed.size,
            totalCompletedBytes = completed.sumOf {
                if (it.totalBytes > 0L) it.totalBytes else it.downloadedBytes
            }
        )
    }.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000L),
        initialValue = DownloadsUiState()
    )

    init {
        viewModelScope.launch {
            downloadRepository.loadPersistedAndSync()
        }
        // Poll active downloads smoothly every 1.2s while ViewModel is alive
        viewModelScope.launch {
            while (isActive) {
                val hasActive = downloadRepository.downloads.value.any {
                    it.status == DownloadStatus.PENDING ||
                        it.status == DownloadStatus.RUNNING ||
                        it.status == DownloadStatus.PAUSED
                }
                if (hasActive) {
                    downloadRepository.syncStatuses()
                }
                delay(1200L)
            }
        }
    }

    fun setFilter(filter: DownloadListFilter) {
        _filter.value = filter
    }

    fun syncNow() {
        viewModelScope.launch {
            downloadRepository.syncStatuses()
        }
    }

    fun startDownload(
        title: String,
        subtitle: String?,
        posterUrl: String?,
        qualityLabel: String,
        audioTag: String?,
        sourceUrl: String,
        subtitleUrl: String? = null,
        wifiOnly: Boolean = false,
        onResult: (Boolean) -> Unit
    ) {
        viewModelScope.launch {
            val res = downloadRepository.enqueueDownload(
                title = title,
                subtitle = subtitle,
                posterUrl = posterUrl,
                qualityLabel = qualityLabel,
                audioTag = audioTag,
                sourceUrl = sourceUrl,
                subtitleUrl = subtitleUrl,
                wifiOnly = wifiOnly
            )
            onResult(res.isSuccess)
        }
    }

    fun deleteDownload(entry: DownloadEntry) {
        viewModelScope.launch {
            downloadRepository.deleteDownload(entry)
        }
    }

    fun pauseDownload(entry: DownloadEntry) {
        downloadRepository.pauseDownload(entry)
    }

    fun resumeDownload(entry: DownloadEntry) {
        downloadRepository.resumeDownload(entry)
    }

    fun retryDownload(entry: DownloadEntry) {
        viewModelScope.launch {
            downloadRepository.retryDownload(entry)
        }
    }

    fun getOfflinePlaybackPayload(entry: DownloadEntry): PlaybackPayload? {
        return downloadRepository.buildOfflinePlaybackPayload(entry)
    }
}
