package com.example.data.download

import com.example.data.model.StreamSource

/**
 * HLS playlists are manifests plus segments, not a single downloadable file.
 */
fun isHlsStreamUrl(url: String): Boolean =
    url.contains(".m3u8", ignoreCase = true)

/**
 * Returns the stream that should actually be downloaded. When [selected] is an HLS
 * playlist, the best matching direct MP4/MKV stream is picked automatically: same
 * audio version first, then the highest resolution, then the most compatible container.
 */
fun bestDownloadableStream(
    selected: StreamSource,
    available: List<StreamSource>
): StreamSource? {
    if (!isHlsStreamUrl(selected.url)) return selected
    val candidates = directVideoStreams(available)
    if (candidates.isEmpty()) return null
    fun sameVersion(stream: StreamSource) =
        stream.isDubbed == selected.isDubbed && stream.isSubtitled == selected.isSubtitled
    return candidates.sortedWith(
        compareByDescending<StreamSource> { sameVersion(it) }
            .thenByDescending { streamResolutionRank(it) }
            .thenByDescending { streamContainerRank(it.url) }
    ).first()
}

/**
 * The single most sensible direct stream for a "download best version" action.
 * [isDubbed]/[isSubtitled] flags restrict the pool to the requested audio version.
 */
fun bestDirectStream(
    available: List<StreamSource>,
    dubbed: Boolean? = null,
    subtitled: Boolean? = null
): StreamSource? {
    val direct = directVideoStreams(available)
    if (direct.isEmpty()) return null
    val filtered = direct.filter { stream ->
        (dubbed == null || stream.isDubbed == dubbed) &&
            (subtitled == null || stream.isSubtitled == subtitled)
    }
    val pool = filtered.ifEmpty { direct }
    return pool.maxWithOrNull(
        compareBy<StreamSource> { streamResolutionRank(it) }
            .thenBy { streamContainerRank(it.url) }
    )
}

fun directVideoStreams(available: List<StreamSource>): List<StreamSource> =
    available.filter { stream ->
        stream.url.isNotBlank() &&
            !isHlsStreamUrl(stream.url) &&
            !isSubtitleFileUrl(stream.url)
    }

private fun isSubtitleFileUrl(url: String): Boolean {
    val path = url.substringBefore('?').lowercase()
    return path.endsWith(".srt") || path.endsWith(".vtt")
}

private fun streamResolutionRank(stream: StreamSource): Int {
    val text = listOfNotNull(stream.quality, stream.label, stream.format).joinToString(" ")
    val match = Regex("(\\d{3,4})\\s*[pP]?").find(text)
    return match?.groupValues?.getOrNull(1)?.toIntOrNull()?.takeIf { it in 144..4320 } ?: 0
}

private fun streamContainerRank(url: String): Int {
    val path = url.substringBefore('?').lowercase()
    return when {
        path.endsWith(".mp4") -> 3
        path.endsWith(".mkv") -> 2
        path.endsWith(".webm") -> 1
        else -> 0
    }
}
