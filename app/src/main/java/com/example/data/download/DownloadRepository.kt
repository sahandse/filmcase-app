package com.example.data.download

import android.app.DownloadManager
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Environment
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.data.model.DownloadEntry
import com.example.data.model.DownloadStatus
import com.example.data.model.PlaybackPayload
import com.example.data.model.StreamSource
import com.example.data.model.SubtitleTrack
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

private val Context.downloadsDataStore by preferencesDataStore(name = "filmcase_downloads")

class DownloadRepository(private val context: Context) {

    private val downloadManager =
        context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager

    private val httpClient = OkHttpClient.Builder().build()
    private val directDownloader = DirectFileDownloader(httpClient)
    private val engineScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val queueMutex = Mutex()
    private val downloadJobs = java.util.concurrent.ConcurrentHashMap<String, Job>()

    private val _downloads = MutableStateFlow<List<DownloadEntry>>(emptyList())
    val downloads: StateFlow<List<DownloadEntry>> = _downloads.asStateFlow()

    suspend fun loadPersistedAndSync() {
        val loaded = readPersistedEntries()
        _downloads.value = loaded
        syncStatuses()
        // Resume downloads that were interrupted by the app being closed.
        _downloads.value
            .filter { it.status == DownloadStatus.RUNNING && it.downloadManagerId <= 0L }
            .forEach { startDownload(it.id) }
    }

    suspend fun enqueueDownload(
        title: String,
        subtitle: String?,
        posterUrl: String?,
        qualityLabel: String,
        audioTag: String?,
        sourceUrl: String,
        subtitleUrl: String? = null,
        wifiOnly: Boolean = false
    ): Result<DownloadEntry> = withContext(Dispatchers.IO) {
        try {
            // HLS playlists cannot be stored by the direct-file downloader.
            if (isHlsStreamUrl(sourceUrl)) {
                return@withContext Result.failure(
                    IllegalStateException("این نسخه پخش آنلاین (HLS) است و فایل قابل دانلود ندارد.")
                )
            }
            val dir = downloadDirectory()
            val ext = inferExtension(sourceUrl)
            val baseName = sanitizeFileName("${title}_${qualityLabel}")
            val fileName = "${baseName}_${System.currentTimeMillis() % 100000}.$ext"
            val targetFile = File(dir, fileName)

            val entry = DownloadEntry(
                id = UUID.randomUUID().toString(),
                downloadManagerId = -1L,
                title = title,
                subtitle = subtitle,
                posterUrl = posterUrl,
                qualityLabel = qualityLabel,
                audioTag = audioTag,
                sourceUrl = sourceUrl,
                localFilePath = targetFile.absolutePath,
                status = DownloadStatus.RUNNING,
                createdAtMs = System.currentTimeMillis(),
                subtitleUrl = subtitleUrl,
                wifiOnly = wifiOnly
            )

            val updated = listOf(entry) + _downloads.value
            _downloads.value = updated
            persistEntries(updated)
            startDownload(entry.id)
            Result.success(entry)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    fun pauseDownload(entry: DownloadEntry) {
        downloadJobs.remove(entry.id)?.cancel()
        updateEntry(entry.id, persist = true) { it.copy(status = DownloadStatus.PAUSED) }
    }

    fun resumeDownload(entry: DownloadEntry) {
        updateEntry(entry.id, persist = true) { it.copy(status = DownloadStatus.RUNNING) }
        startDownload(entry.id)
    }

    suspend fun syncStatuses() = withContext(Dispatchers.IO) {
        val current = _downloads.value
        if (current.isEmpty()) return@withContext

        // Legacy entries created by the old DownloadManager implementation.
        val legacyIds = current
            .filter { it.downloadManagerId > 0L }
            .map { it.downloadManagerId }
            .toLongArray()
        val liveInfo = mutableMapOf<Long, Triple<DownloadStatus, Long, Long>>()

        if (legacyIds.isNotEmpty()) {
            runCatching {
                val query = DownloadManager.Query().setFilterById(*legacyIds)
                downloadManager.query(query)?.use { cursor ->
                    val idCol = cursor.getColumnIndex(DownloadManager.COLUMN_ID)
                    val statusCol = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS)
                    val downloadedCol = cursor.getColumnIndex(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR)
                    val totalCol = cursor.getColumnIndex(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                    while (cursor.moveToNext()) {
                        val id = if (idCol >= 0) cursor.getLong(idCol) else -1L
                        val rawStatus = if (statusCol >= 0) cursor.getInt(statusCol) else 0
                        val downloaded = if (downloadedCol >= 0) cursor.getLong(downloadedCol).coerceAtLeast(0L) else 0L
                        val total = if (totalCol >= 0) cursor.getLong(totalCol).coerceAtLeast(0L) else 0L
                        val status = when (rawStatus) {
                            DownloadManager.STATUS_SUCCESSFUL -> DownloadStatus.COMPLETED
                            DownloadManager.STATUS_RUNNING -> DownloadStatus.RUNNING
                            DownloadManager.STATUS_PAUSED -> DownloadStatus.PAUSED
                            DownloadManager.STATUS_FAILED -> DownloadStatus.FAILED
                            else -> DownloadStatus.PENDING
                        }
                        if (id > 0L) {
                            liveInfo[id] = Triple(status, downloaded, total)
                        }
                    }
                }
            }
        }

        var changed = false
        val synced = current.map { entry ->
            val info = liveInfo[entry.downloadManagerId]
            val updatedEntry = if (info != null) {
                entry.copy(
                    status = info.first,
                    downloadedBytes = info.second,
                    totalBytes = if (info.third > 0L) info.third else entry.totalBytes
                )
            } else if (entry.downloadManagerId <= 0L) {
                val file = File(entry.localFilePath)
                if (entry.status == DownloadStatus.COMPLETED && file.exists() && file.length() > 0L) {
                    entry.copy(downloadedBytes = file.length(), totalBytes = file.length())
                } else {
                    entry
                }
            } else {
                entry
            }
            if (updatedEntry != entry) changed = true
            updatedEntry
        }

        if (changed) {
            _downloads.value = synced
            persistEntries(synced)
        }
    }

    suspend fun deleteDownload(entry: DownloadEntry) = withContext(Dispatchers.IO) {
        downloadJobs.remove(entry.id)?.cancel()
        if (entry.downloadManagerId > 0L) {
            runCatching { downloadManager.remove(entry.downloadManagerId) }
        }
        runCatching {
            val file = File(entry.localFilePath)
            if (file.exists()) file.delete()
        }
        val remaining = _downloads.value.filterNot { it.id == entry.id }
        _downloads.value = remaining
        persistEntries(remaining)
    }

    suspend fun retryDownload(entry: DownloadEntry): Result<DownloadEntry> {
        deleteDownload(entry)
        return enqueueDownload(
            title = entry.title,
            subtitle = entry.subtitle,
            posterUrl = entry.posterUrl,
            qualityLabel = entry.qualityLabel,
            audioTag = entry.audioTag,
            sourceUrl = entry.sourceUrl,
            subtitleUrl = entry.subtitleUrl,
            wifiOnly = entry.wifiOnly
        )
    }

    fun buildOfflinePlaybackPayload(entry: DownloadEntry): PlaybackPayload? {
        val file = File(entry.localFilePath)
        val playableUrl = if (file.exists() && file.length() > 0L) {
            Uri.fromFile(file).toString()
        } else {
            return null
        }
        val sidecar = findSidecarSubtitle(file)
        val subtitles = if (sidecar != null) {
            listOf(
                SubtitleTrack(
                    label = "زیرنویس فارسی",
                    language = "fa",
                    url = Uri.fromFile(sidecar).toString()
                )
            )
        } else {
            emptyList()
        }
        return PlaybackPayload(
            title = entry.title,
            subtitle = listOfNotNull(entry.subtitle, entry.qualityLabel, entry.audioTag)
                .joinToString(" • ")
                .ifBlank { null },
            streams = listOf(
                StreamSource(
                    label = entry.qualityLabel,
                    url = playableUrl,
                    audioTag = entry.audioTag
                )
            ),
            subtitles = subtitles
        )
    }

    private fun startDownload(entryId: String) {
        if (downloadJobs[entryId]?.isActive == true) return
        downloadJobs[entryId] = engineScope.launch {
            try {
                queueMutex.withLock {
                    val entry = _downloads.value.firstOrNull { it.id == entryId } ?: return@launch
                    if (entry.status != DownloadStatus.RUNNING) return@launch
                    if (entry.wifiOnly && isMeteredNetwork()) {
                        updateEntry(entryId, persist = true) { it.copy(status = DownloadStatus.PAUSED) }
                        return@launch
                    }

                    val target = File(entry.localFilePath)
                    val startByte = if (target.exists()) target.length() else 0L
                    updateEntry(entryId) { it.copy(downloadedBytes = startByte) }

                    var lastPersist = 0L
                    directDownloader.download(entry.sourceUrl, target, startByte) { done, total ->
                        updateEntry(entryId) {
                            it.copy(
                                downloadedBytes = done,
                                totalBytes = if (total > 0L) total else it.totalBytes
                            )
                        }
                        val now = System.currentTimeMillis()
                        if (now - lastPersist > 1500L) {
                            lastPersist = now
                            persistSnapshot()
                        }
                    }

                    val size = target.length()
                    updateEntry(entryId, persist = true) {
                        it.copy(
                            status = DownloadStatus.COMPLETED,
                            downloadedBytes = size,
                            totalBytes = size
                        )
                    }
                    downloadSubtitleSidecar(_downloads.value.firstOrNull { it.id == entryId })
                }
            } catch (_: CancellationException) {
                // Pause and delete set the resulting status themselves.
            } catch (_: Throwable) {
                updateEntry(entryId, persist = true) { it.copy(status = DownloadStatus.FAILED) }
            } finally {
                downloadJobs.remove(entryId)
            }
        }
    }

    private fun updateEntry(
        id: String,
        persist: Boolean = false,
        transform: (DownloadEntry) -> DownloadEntry
    ) {
        val current = _downloads.value
        val index = current.indexOfFirst { it.id == id }
        if (index < 0) return
        val updated = current.toMutableList().also { it[index] = transform(it[index]) }
        _downloads.value = updated
        if (persist) persistSnapshot()
    }

    private fun persistSnapshot() {
        engineScope.launch { persistEntries(_downloads.value) }
    }

    private suspend fun downloadSubtitleSidecar(entry: DownloadEntry?) {
        val url = entry?.subtitleUrl?.takeIf { it.isNotBlank() } ?: return
        val video = File(entry.localFilePath)
        if (!video.exists() || video.length() == 0L) return
        val extension = if (url.contains(".vtt", ignoreCase = true)) "vtt" else "srt"
        val target = File(video.parentFile, "${video.nameWithoutExtension}.$extension")
        if (target.exists() && target.length() > 0L) return
        runCatching {
            httpClient.newCall(Request.Builder().url(url).build()).execute().use { response ->
                if (!response.isSuccessful) return@use
                val bytes = response.body?.bytes() ?: return@use
                target.writeBytes(bytes)
            }
        }
    }

    private fun findSidecarSubtitle(video: File): File? {
        val base = video.nameWithoutExtension
        return listOf("fa.srt", "fa.vtt", "srt", "vtt")
            .map { File(video.parentFile, "$base.$it") }
            .firstOrNull { it.exists() && it.length() > 0L }
    }

    private fun isMeteredNetwork(): Boolean {
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        val network = manager.activeNetwork ?: return false
        val capabilities = manager.getNetworkCapabilities(network) ?: return false
        return !capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
    }

    private fun downloadDirectory(): File {
        val dir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: File(context.filesDir, "downloads")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private suspend fun readPersistedEntries(): List<DownloadEntry> = withContext(Dispatchers.IO) {
        try {
            val prefs = context.downloadsDataStore.data.first()
            val raw = prefs[KEY_ENTRIES] ?: return@withContext emptyList()
            val arr = JSONArray(raw)
            buildList {
                for (i in 0 until arr.length()) {
                    val o = arr.optJSONObject(i) ?: continue
                    add(
                        DownloadEntry(
                            id = o.optString("id"),
                            downloadManagerId = o.optLong("dm_id", -1L),
                            title = o.optString("title"),
                            subtitle = o.optString("subtitle").takeIf { it.isNotBlank() },
                            posterUrl = o.optString("poster_url").takeIf { it.isNotBlank() },
                            qualityLabel = o.optString("quality_label", "اصلی"),
                            audioTag = o.optString("audio_tag").takeIf { it.isNotBlank() },
                            sourceUrl = o.optString("source_url"),
                            localFilePath = o.optString("local_file_path"),
                            status = runCatching {
                                DownloadStatus.valueOf(o.optString("status", DownloadStatus.PENDING.name))
                            }.getOrDefault(DownloadStatus.PENDING),
                            downloadedBytes = o.optLong("downloaded_bytes", 0L),
                            totalBytes = o.optLong("total_bytes", 0L),
                            createdAtMs = o.optLong("created_at_ms", System.currentTimeMillis()),
                            subtitleUrl = o.optString("subtitle_url").takeIf { it.isNotBlank() },
                            wifiOnly = o.optBoolean("wifi_only", false)
                        )
                    )
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private suspend fun persistEntries(entries: List<DownloadEntry>) {
        val arr = JSONArray()
        entries.forEach { e ->
            arr.put(
                JSONObject().apply {
                    put("id", e.id)
                    put("dm_id", e.downloadManagerId)
                    put("title", e.title)
                    put("subtitle", e.subtitle.orEmpty())
                    put("poster_url", e.posterUrl.orEmpty())
                    put("quality_label", e.qualityLabel)
                    put("audio_tag", e.audioTag.orEmpty())
                    put("source_url", e.sourceUrl)
                    put("local_file_path", e.localFilePath)
                    put("status", e.status.name)
                    put("downloaded_bytes", e.downloadedBytes)
                    put("total_bytes", e.totalBytes)
                    put("created_at_ms", e.createdAtMs)
                    put("subtitle_url", e.subtitleUrl.orEmpty())
                    put("wifi_only", e.wifiOnly)
                }
            )
        }
        runCatching {
            context.downloadsDataStore.edit { prefs ->
                prefs[KEY_ENTRIES] = arr.toString()
            }
        }
    }

    private fun inferExtension(url: String): String {
        val cleanPath = Uri.parse(url).path.orEmpty().lowercase()
        return when {
            cleanPath.endsWith(".mkv") -> "mkv"
            cleanPath.endsWith(".mp4") -> "mp4"
            cleanPath.endsWith(".webm") -> "webm"
            cleanPath.endsWith(".srt") -> "srt"
            cleanPath.endsWith(".vtt") -> "vtt"
            else -> "mp4"
        }
    }

    private fun sanitizeFileName(input: String): String {
        return input
            .replace(Regex("[^a-zA-Z0-9\\u0600-\\u06FF_-]"), "_")
            .replace(Regex("_+"), "_")
            .trim('_')
            .take(42)
            .ifBlank { "filmcase_video" }
    }

    companion object {
        private val KEY_ENTRIES = stringPreferencesKey("download_entries_json")
    }
}
