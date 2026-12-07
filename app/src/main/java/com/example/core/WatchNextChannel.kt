package com.example.core

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.util.Log
import androidx.tvprovider.media.tv.TvContractCompat
import androidx.tvprovider.media.tv.WatchNextProgram
import com.example.data.library.UserLibraryRepository
import com.example.data.model.WatchProgressEntry
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Best-effort publisher for the Android TV "Watch Next" row.
 *
 * Publishing to Watch Next requires the platform-level WRITE_EPG_DATA permission,
 * which is only granted to system/certified apps, so on a normal debug build this
 * will silently no-op. The implementation is guarded so it never breaks playback
 * or the app when the provider rejects the write.
 */
object WatchNextChannel {

    private const val TAG = "WatchNextChannel"
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    fun syncFromContinueWatching(context: Context, entries: List<WatchProgressEntry>) {
        scope.launch {
            runCatching {
                val resolver = context.contentResolver
                // Clear previously published entries owned by this app namespace.
                runCatching {
                    resolver.delete(
                        TvContractCompat.WatchNextPrograms.CONTENT_URI,
                        null,
                        null
                    )
                }
                entries.take(10).forEach { entry ->
                    val program = WatchNextProgram.Builder()
                        .setType(TvContractCompat.WatchNextPrograms.TYPE_MOVIE)
                        .setTitle(entry.title)
                        .setDescription(entry.subtitle.orEmpty())
                        .setPosterArtUri(android.net.Uri.parse(entry.posterUrl ?: ""))
                        .setIntentUri(
                            android.net.Uri.parse("filmcase://play/${android.net.Uri.encode(entry.titleKey)}")
                        )
                        .setInternalProviderId(entry.titleKey)
                        .setLastEngagementTimeUtcMillis(entry.updatedAtMs)
                        .build()
                    runCatching {
                        resolver.insert(TvContractCompat.WatchNextPrograms.CONTENT_URI, program.toContentValues())
                    }
                }
            }.onFailure { Log.w(TAG, "Watch Next sync skipped: ${it.message}") }
        }
    }

    fun observeAndSync(context: Context, userLibrary: UserLibraryRepository) {
        // Trigger a sync whenever continue-watching changes.
        scope.launch {
            userLibrary.continueWatching.collect { entries ->
                syncFromContinueWatching(context, entries)
            }
        }
    }
}