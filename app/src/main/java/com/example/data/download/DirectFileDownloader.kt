package com.example.data.download

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.File
import java.io.FileOutputStream

/**
 * Resumable HTTP file downloader used for direct MP4/MKV links.
 *
 * When [startByte] is greater than zero the request asks for the remaining byte range;
 * servers that ignore the range are handled by restarting the file from scratch.
 */
class DirectFileDownloader(private val client: OkHttpClient) {

    suspend fun download(
        url: String,
        target: File,
        startByte: Long,
        onProgress: suspend (downloaded: Long, total: Long) -> Unit
    ) = withContext(Dispatchers.IO) {
        val request = Request.Builder()
            .url(url)
            .apply { if (startByte > 0L) header("Range", "bytes=$startByte-") }
            .build()

        client.newCall(request).execute().use { response ->
            if (!response.isSuccessful) error("HTTP ${response.code}")
            val partial = response.code == 206
            val append = partial && startByte > 0L && target.exists()
            if (!append && target.exists()) target.delete()
            target.parentFile?.mkdirs()

            val total = when {
                partial -> parseContentRangeTotal(response.header("Content-Range"))
                    ?: (startByte + (response.body?.contentLength() ?: 0L))
                else -> response.body?.contentLength() ?: 0L
            }

            val source = response.body?.byteStream() ?: error("Empty response body")
            var written = if (append) target.length() else 0L
            FileOutputStream(target, append).use { sink ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    currentCoroutineContext().ensureActive()
                    val read = source.read(buffer)
                    if (read == -1) break
                    sink.write(buffer, 0, read)
                    written += read
                    onProgress(written, total)
                }
                sink.flush()
            }
            if (written == 0L) error("Download produced no bytes")
        }
    }

    private fun parseContentRangeTotal(header: String?): Long? {
        if (header.isNullOrBlank()) return null
        val total = header.substringAfter('/', "").trim()
        return total.toLongOrNull()
    }
}
