package com.example.data.download

import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Environment
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.data.model.DownloadEntry
import com.example.data.model.DownloadStatus
import com.example.data.model.PlaybackPayload
import com.example.data.model.StreamSource
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

private val Context.downloadsDataStore by preferencesDataStore(name = "filmcase_downloads")

class DownloadRepository(private val context: Context) {

    private val downloadManager =
        context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager

    private val _downloads = MutableStateFlow<List<DownloadEntry>>(emptyList())
    val downloads: StateFlow<List<DownloadEntry>> = _downloads.asStateFlow()

    suspend fun loadPersistedAndSync() {
        val loaded = readPersistedEntries()
        _downloads.value = loaded
        syncStatuses()
    }

    suspend fun enqueueDownload(
        title: String,
        subtitle: String?,
        posterUrl: String?,
        qualityLabel: String,
        audioTag: String?,
        sourceUrl: String,
        wifiOnly: Boolean = false
    ): Result<DownloadEntry> = withContext(Dispatchers.IO) {
        try {
            // HLS playlists are a manifest plus segments; the system DownloadManager
            // can only store the text manifest, which produces an unplayable file.
            if (sourceUrl.contains(".m3u8", ignoreCase = true)) {
                return@withContext Result.failure(
                    IllegalStateException("این نسخه پخش آنلاین (HLS) است و فایل قابل دانلود ندارد. کیفیت MP4 را انتخاب کنید.")
                )
            }
            val uri = Uri.parse(sourceUrl)
            val ext = inferExtension(sourceUrl)
            val baseName = sanitizeFileName("${title}_${qualityLabel}")
            val fileName = "${baseName}_${System.currentTimeMillis() % 100000}.$ext"

            val dir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
                ?: File(context.filesDir, "downloads").apply { mkdirs() }
            if (!dir.exists()) dir.mkdirs()
            val targetFile = File(dir, fileName)

            val request = DownloadManager.Request(uri).apply {
                setTitle(title)
                setDescription(listOfNotNull(subtitle, qualityLabel, audioTag).joinToString(" • "))
                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                setAllowedOverMetered(!wifiOnly)
                setAllowedOverRoaming(!wifiOnly)
                setDestinationInExternalFilesDir(
                    context,
                    Environment.DIRECTORY_DOWNLOADS,
                    fileName
                )
            }

            val dmId = downloadManager.enqueue(request)
            val entry = DownloadEntry(
                id = UUID.randomUUID().toString(),
                downloadManagerId = dmId,
                title = title,
                subtitle = subtitle,
                posterUrl = posterUrl,
                qualityLabel = qualityLabel,
                audioTag = audioTag,
                sourceUrl = sourceUrl,
                localFilePath = targetFile.absolutePath,
                status = DownloadStatus.PENDING,
                createdAtMs = System.currentTimeMillis()
            )

            val updated = listOf(entry) + _downloads.value
            _downloads.value = updated
            persistEntries(updated)
            Result.success(entry)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun syncStatuses() = withContext(Dispatchers.IO) {
        val current = _downloads.value
        if (current.isEmpty()) return@withContext

        val dmIds = current.map { it.downloadManagerId }.filter { it > 0L }.toLongArray()
        val liveInfo = mutableMapOf<Long, Triple<DownloadStatus, Long, Long>>()

        if (dmIds.isNotEmpty()) {
            runCatching {
                val query = DownloadManager.Query().setFilterById(*dmIds)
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
            } else {
                val file = File(entry.localFilePath)
                if (file.exists() && file.length() > 0L && entry.status == DownloadStatus.COMPLETED) {
                    entry.copy(downloadedBytes = file.length(), totalBytes = file.length())
                } else {
                    entry
                }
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
            sourceUrl = entry.sourceUrl
        )
    }

    fun buildOfflinePlaybackPayload(entry: DownloadEntry): PlaybackPayload? {
        val file = File(entry.localFilePath)
        val playableUrl = if (file.exists() && file.length() > 0L) {
            Uri.fromFile(file).toString()
        } else {
            return null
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
            )
        )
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
                            createdAtMs = o.optLong("created_at_ms", System.currentTimeMillis())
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
            cleanPath.endsWith(".m3u8") -> "m3u8"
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
