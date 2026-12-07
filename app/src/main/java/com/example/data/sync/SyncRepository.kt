package com.example.data.sync

import android.content.Context
import com.example.data.auth.AuthRepository
import com.example.data.library.UserLibraryRepository
import com.example.data.model.WatchProgressEntry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject

class SyncRepository(
    private val context: Context,
    private val auth: AuthRepository,
    private val library: UserLibraryRepository
) {
    private val client = OkHttpClient()
    private val baseUrl = com.example.core.ApiConstants.BASE_API_URL

    suspend fun pushAll(): Result<Int> = withContext(Dispatchers.IO) {
        val token = auth.token() ?: return@withContext Result.failure(IllegalStateException("Not logged in"))
        runCatching {
            val watchlistKeys = library.watchlist.value.map { it.detailKey }.distinct()
            val body = JSONObject().put("title_keys", JSONArray(watchlistKeys)).toString()
            val request = Request.Builder()
                .url("$baseUrl/watchlist/sync")
                .header("Authorization", "Bearer $token")
                .post(body.toRequestBody("application/json".toMediaType()))
                .build()
            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) error("HTTP ${response.code}")
            }

            val progressItems = library.continueWatching.value.map { entry ->
                JSONObject()
                    .put("title_key", entry.titleKey)
                    .put("stream_url", entry.streamUrl)
                    .put("position_ms", entry.positionMs)
                    .put("duration_ms", entry.durationMs)
            }
            val progressBody = JSONObject().put("items", JSONArray(progressItems)).toString()
            val progressRequest = Request.Builder()
                .url("$baseUrl/progress/sync")
                .header("Authorization", "Bearer $token")
                .post(progressBody.toRequestBody("application/json".toMediaType()))
                .build()
            client.newCall(progressRequest).execute().use { response ->
                if (!response.isSuccessful) error("HTTP ${response.code}")
            }
            watchlistKeys.size + progressItems.size
        }
    }

    suspend fun pullCounts(): Result<Pair<Int, Int>> = withContext(Dispatchers.IO) {
        val token = auth.token() ?: return@withContext Result.failure(IllegalStateException("Not logged in"))
        runCatching {
            val watchlistRequest = Request.Builder()
                .url("$baseUrl/watchlist")
                .header("Authorization", "Bearer $token")
                .get()
                .build()
            val watchlistCount = client.newCall(watchlistRequest).execute().use { response ->
                if (!response.isSuccessful) error("HTTP ${response.code}")
                JSONObject(response.body?.string().orEmpty()).getJSONArray("data").length()
            }

            val progressRequest = Request.Builder()
                .url("$baseUrl/progress")
                .header("Authorization", "Bearer $token")
                .get()
                .build()
            val progressCount = client.newCall(progressRequest).execute().use { response ->
                if (!response.isSuccessful) error("HTTP ${response.code}")
                JSONObject(response.body?.string().orEmpty()).getJSONArray("data").length()
            }
            watchlistCount to progressCount
        }
    }
}
