package com.example.data.library

import android.content.Context
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.data.model.AppPreferences
import com.example.data.model.MediaTitle
import com.example.data.model.SubtitleBgPreset
import com.example.data.model.SubtitleColorPreset
import com.example.data.model.UserTitleReview
import com.example.data.model.WatchProgressEntry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

private val Context.userLibraryDataStore by preferencesDataStore(name = "filmcase_user_library")

class UserLibraryRepository(private val context: Context) {

    private val _continueWatching = MutableStateFlow<List<WatchProgressEntry>>(emptyList())
    val continueWatching: StateFlow<List<WatchProgressEntry>> = _continueWatching.asStateFlow()

    private val _watchlist = MutableStateFlow<List<MediaTitle>>(emptyList())
    val watchlist: StateFlow<List<MediaTitle>> = _watchlist.asStateFlow()

    private val _recentSearches = MutableStateFlow<List<String>>(emptyList())
    val recentSearches: StateFlow<List<String>> = _recentSearches.asStateFlow()

    private val _preferences = MutableStateFlow(AppPreferences())
    val preferences: StateFlow<AppPreferences> = _preferences.asStateFlow()

    private val _watchedKeys = MutableStateFlow<Set<String>>(emptySet())
    val watchedKeys: StateFlow<Set<String>> = _watchedKeys.asStateFlow()

    private val _watchedTitles = MutableStateFlow<List<MediaTitle>>(emptyList())
    val watchedTitles: StateFlow<List<MediaTitle>> = _watchedTitles.asStateFlow()

    private val _episodeProgress = MutableStateFlow<Map<String, Float>>(emptyMap())
    val episodeProgress: StateFlow<Map<String, Float>> = _episodeProgress.asStateFlow()

    private val _genreCounts = MutableStateFlow<Map<String, Int>>(emptyMap())
    val genreCounts: StateFlow<Map<String, Int>> = _genreCounts.asStateFlow()

    private val _userReviews = MutableStateFlow<Map<String, UserTitleReview>>(emptyMap())
    val userReviews: StateFlow<Map<String, UserTitleReview>> = _userReviews.asStateFlow()

    @Volatile
    private var loaded = false

    suspend fun loadAll() = withContext(Dispatchers.IO) {
        if (loaded) return@withContext
        loaded = true
        runCatching {
            val prefs = context.userLibraryDataStore.data.first()
            prefs[KEY_CONTINUE_WATCHING]?.let { _continueWatching.value = decodeContinueWatching(it) }
            prefs[KEY_WATCHLIST]?.let { _watchlist.value = decodeWatchlist(it) }
            prefs[KEY_RECENT_SEARCHES]?.let { _recentSearches.value = decodeRecentSearches(it) }
            prefs[KEY_PREFERENCES]?.let { _preferences.value = decodePreferences(it) }
            prefs[KEY_WATCHED_KEYS]?.let { _watchedKeys.value = decodeStringSet(it) }
            prefs[KEY_WATCHED_TITLES]?.let { _watchedTitles.value = decodeWatchlist(it) }
            prefs[KEY_EPISODE_PROGRESS]?.let { _episodeProgress.value = decodeFloatMap(it) }
            prefs[KEY_GENRE_COUNTS]?.let { _genreCounts.value = decodeIntMap(it) }
            prefs[KEY_USER_REVIEWS]?.let { _userReviews.value = decodeUserReviews(it) }
        }
    }

    suspend fun recordTitleInterest(title: MediaTitle) = withContext(Dispatchers.IO) {
        if (title.genres.isEmpty()) return@withContext
        val updated = _genreCounts.value.toMutableMap()
        title.genres.forEach { g ->
            val clean = g.trim()
            if (clean.isNotBlank()) {
                updated[clean] = (updated[clean] ?: 0) + 1
            }
        }
        _genreCounts.value = updated
        persistString(KEY_GENRE_COUNTS, encodeIntMap(updated))
    }

    suspend fun saveWatchProgress(entry: WatchProgressEntry) = withContext(Dispatchers.IO) {
        if (entry.titleKey.isBlank() || entry.streamUrl.isBlank()) return@withContext
        if (entry.positionMs < 3_000L) return@withContext

        val current = _continueWatching.value.filterNot { it.titleKey == entry.titleKey }
        val completed = entry.durationMs > 60_000L && entry.progressFraction >= 0.92f
        val updated = if (completed) {
            current
        } else {
            (listOf(entry.copy(updatedAtMs = System.currentTimeMillis())) + current).take(15)
        }
        _continueWatching.value = updated
        persistString(KEY_CONTINUE_WATCHING, encodeContinueWatching(updated))

        // Track episode-level progress & watched badge
        val epKey = buildEpisodeProgressKey(entry.titleKey, entry.subtitle)
        if (entry.durationMs > 0L) {
            val updatedMap = _episodeProgress.value.toMutableMap()
            updatedMap[epKey] = entry.progressFraction
            _episodeProgress.value = updatedMap
            persistString(KEY_EPISODE_PROGRESS, encodeFloatMap(updatedMap))

            if (entry.progressFraction >= 0.85f) {
                val updatedWatched = _watchedKeys.value + epKey + entry.titleKey
                _watchedKeys.value = updatedWatched
                persistString(KEY_WATCHED_KEYS, encodeStringSet(updatedWatched))

                if (_watchedTitles.value.none { it.detailKey == entry.titleKey }) {
                    val watchedTitle = MediaTitle(
                        id = entry.titleKey,
                        titleFa = entry.title,
                        posterUrl = entry.posterUrl,
                        backdropUrl = entry.backdropUrl
                    )
                    val updatedTitles = (listOf(watchedTitle) + _watchedTitles.value).take(120)
                    _watchedTitles.value = updatedTitles
                    persistString(KEY_WATCHED_TITLES, encodeWatchlist(updatedTitles))
                }
            }
        }
    }

    suspend fun removeWatchProgress(titleKey: String) = withContext(Dispatchers.IO) {
        val updated = _continueWatching.value.filterNot { it.titleKey == titleKey }
        _continueWatching.value = updated
        persistString(KEY_CONTINUE_WATCHING, encodeContinueWatching(updated))
    }

    fun getProgressFor(titleKey: String): WatchProgressEntry? {
        return _continueWatching.value.firstOrNull { it.titleKey == titleKey }
    }

    suspend fun toggleBookmark(title: MediaTitle): Boolean = withContext(Dispatchers.IO) {
        val exists = _watchlist.value.any { it.detailKey == title.detailKey }
        val updated = if (exists) {
            _watchlist.value.filterNot { it.detailKey == title.detailKey }
        } else {
            listOf(title) + _watchlist.value
        }
        _watchlist.value = updated
        persistString(KEY_WATCHLIST, encodeWatchlist(updated))
        if (!exists) {
            recordTitleInterest(title)
        }
        !exists
    }

    fun isBookmarked(titleKey: String): Boolean {
        return _watchlist.value.any { it.detailKey == titleKey }
    }

    suspend fun addRecentSearch(query: String) = withContext(Dispatchers.IO) {
        val clean = query.trim()
        if (clean.length < 2) return@withContext
        val updated = (listOf(clean) + _recentSearches.value.filterNot { it.equals(clean, ignoreCase = true) }).take(10)
        _recentSearches.value = updated
        persistString(KEY_RECENT_SEARCHES, encodeRecentSearches(updated))
    }

    suspend fun removeRecentSearch(query: String) = withContext(Dispatchers.IO) {
        val updated = _recentSearches.value.filterNot { it == query }
        _recentSearches.value = updated
        persistString(KEY_RECENT_SEARCHES, encodeRecentSearches(updated))
    }

    suspend fun clearRecentSearches() = withContext(Dispatchers.IO) {
        _recentSearches.value = emptyList()
        persistString(KEY_RECENT_SEARCHES, "[]")
    }

    suspend fun updatePreferences(transform: (AppPreferences) -> AppPreferences) = withContext(Dispatchers.IO) {
        val updated = transform(_preferences.value)
        _preferences.value = updated
        persistString(KEY_PREFERENCES, encodePreferences(updated))
    }

    suspend fun saveUserReview(titleKey: String, rating: Int, note: String) = withContext(Dispatchers.IO) {
        if (titleKey.isBlank()) return@withContext
        val cleanRating = rating.coerceIn(0, 5)
        val cleanNote = note.trim()
        val updated = _userReviews.value.toMutableMap()
        if (cleanRating == 0 && cleanNote.isEmpty()) {
            updated.remove(titleKey)
        } else {
            updated[titleKey] = UserTitleReview(
                titleKey = titleKey,
                rating = cleanRating,
                note = cleanNote,
                updatedAtMs = System.currentTimeMillis()
            )
        }
        _userReviews.value = updated
        persistString(KEY_USER_REVIEWS, encodeUserReviews(updated))
    }

    suspend fun deleteUserReview(titleKey: String) = withContext(Dispatchers.IO) {
        if (titleKey !in _userReviews.value) return@withContext
        val updated = _userReviews.value.toMutableMap()
        updated.remove(titleKey)
        _userReviews.value = updated
        persistString(KEY_USER_REVIEWS, encodeUserReviews(updated))
    }

    private suspend fun persistString(key: androidx.datastore.preferences.core.Preferences.Key<String>, value: String) {
        runCatching {
            context.userLibraryDataStore.edit { prefs ->
                prefs[key] = value
            }
        }
    }

    private fun encodeContinueWatching(list: List<WatchProgressEntry>): String {
        val arr = JSONArray()
        list.forEach { e ->
            arr.put(
                JSONObject().apply {
                    put("key", e.titleKey)
                    put("title", e.title)
                    put("subtitle", e.subtitle.orEmpty())
                    put("poster", e.posterUrl.orEmpty())
                    put("backdrop", e.backdropUrl.orEmpty())
                    put("url", e.streamUrl)
                    put("label", e.streamLabel)
                    put("pos", e.positionMs)
                    put("dur", e.durationMs)
                    put("ts", e.updatedAtMs)
                }
            )
        }
        return arr.toString()
    }

    private fun decodeContinueWatching(raw: String): List<WatchProgressEntry> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    WatchProgressEntry(
                        titleKey = o.optString("key"),
                        title = o.optString("title"),
                        subtitle = o.optString("subtitle").takeIf { it.isNotBlank() },
                        posterUrl = o.optString("poster").takeIf { it.isNotBlank() },
                        backdropUrl = o.optString("backdrop").takeIf { it.isNotBlank() },
                        streamUrl = o.optString("url"),
                        streamLabel = o.optString("label", "پخش اصلی"),
                        positionMs = o.optLong("pos", 0L),
                        durationMs = o.optLong("dur", 0L),
                        updatedAtMs = o.optLong("ts", 0L)
                    )
                )
            }
        }
    }.getOrDefault(emptyList())

    private fun encodeWatchlist(list: List<MediaTitle>): String {
        val arr = JSONArray()
        list.forEach { t ->
            arr.put(
                JSONObject().apply {
                    put("id", t.id)
                    put("slug", t.slug.orEmpty())
                    put("titleFa", t.titleFa.orEmpty())
                    put("titleEn", t.titleEn.orEmpty())
                    put("type", t.type.orEmpty())
                    put("poster", t.posterUrl.orEmpty())
                    put("backdrop", t.backdropUrl.orEmpty())
                    put("year", t.year.orEmpty())
                    put("rating", t.rating.orEmpty())
                    put("summary", t.summary.orEmpty())
                    put("dub", t.effectiveHasDubbed)
                    put("sub", t.effectiveHasSubtitle)
                    put("genres", JSONArray(t.genres))
                }
            )
        }
        return arr.toString()
    }

    private fun decodeWatchlist(raw: String): List<MediaTitle> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val gArr = o.optJSONArray("genres")
                val genres = buildList {
                    if (gArr != null) {
                        for (j in 0 until gArr.length()) {
                            gArr.optString(j).takeIf { it.isNotBlank() }?.let { add(it) }
                        }
                    }
                }
                add(
                    MediaTitle(
                        id = o.optString("id"),
                        slug = o.optString("slug").takeIf { it.isNotBlank() },
                        titleFa = o.optString("titleFa").takeIf { it.isNotBlank() },
                        titleEn = o.optString("titleEn").takeIf { it.isNotBlank() },
                        type = o.optString("type").takeIf { it.isNotBlank() },
                        posterUrl = o.optString("poster").takeIf { it.isNotBlank() },
                        backdropUrl = o.optString("backdrop").takeIf { it.isNotBlank() },
                        year = o.optString("year").takeIf { it.isNotBlank() },
                        rating = o.optString("rating").takeIf { it.isNotBlank() },
                        summary = o.optString("summary").takeIf { it.isNotBlank() },
                        genres = genres,
                        isDubbed = o.optBoolean("dub", false),
                        hasSubtitle = o.optBoolean("sub", false)
                    )
                )
            }
        }
    }.getOrDefault(emptyList())

    private fun encodeRecentSearches(list: List<String>): String = JSONArray(list).toString()

    private fun decodeRecentSearches(raw: String): List<String> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                arr.optString(i).takeIf { it.isNotBlank() }?.let { add(it) }
            }
        }
    }.getOrDefault(emptyList())

    private fun encodeStringSet(set: Set<String>): String = JSONArray(set.toList()).toString()

    private fun decodeStringSet(raw: String): Set<String> = runCatching {
        val arr = JSONArray(raw)
        buildSet {
            for (i in 0 until arr.length()) {
                arr.optString(i).takeIf { it.isNotBlank() }?.let { add(it) }
            }
        }
    }.getOrDefault(emptySet())

    private fun encodeFloatMap(map: Map<String, Float>): String {
        val obj = JSONObject()
        map.forEach { (k, v) -> obj.put(k, v.toDouble()) }
        return obj.toString()
    }

    private fun decodeFloatMap(raw: String): Map<String, Float> = runCatching {
        val obj = JSONObject(raw)
        buildMap {
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                put(k, obj.optDouble(k, 0.0).toFloat())
            }
        }
    }.getOrDefault(emptyMap())

    private fun encodeIntMap(map: Map<String, Int>): String {
        val obj = JSONObject()
        map.forEach { (k, v) -> obj.put(k, v) }
        return obj.toString()
    }

    private fun decodeIntMap(raw: String): Map<String, Int> = runCatching {
        val obj = JSONObject(raw)
        buildMap {
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                put(k, obj.optInt(k, 0))
            }
        }
    }.getOrDefault(emptyMap())

    private fun encodePreferences(p: AppPreferences): String {
        return JSONObject().apply {
            put("defaultQuality", p.defaultQuality)
            put("wifiOnly", p.wifiOnlyDownloads)
            put("autoNext", p.autoNextEpisode)
            put("subSize", p.subtitleSizeSp.toDouble())
            put("subColor", p.subtitleColor.name)
            put("subBg", p.subtitleBg.name)
            put("kidsMode", p.kidsModeEnabled)
            put("parentalPin", p.parentalPin)
            put("newEpisodesNotify", p.newEpisodesNotifications)
            put("forceTvMode", p.forceTvMode)
        }.toString()
    }

    private fun decodePreferences(raw: String): AppPreferences = runCatching {
        val o = JSONObject(raw)
        AppPreferences(
            defaultQuality = o.optString("defaultQuality", "AUTO"),
            wifiOnlyDownloads = o.optBoolean("wifiOnly", false),
            autoNextEpisode = o.optBoolean("autoNext", true),
            subtitleSizeSp = o.optDouble("subSize", 20.0).toFloat(),
            subtitleColor = runCatching {
                SubtitleColorPreset.valueOf(o.optString("subColor", SubtitleColorPreset.WHITE.name))
            }.getOrDefault(SubtitleColorPreset.WHITE),
            subtitleBg = runCatching {
                SubtitleBgPreset.valueOf(o.optString("subBg", SubtitleBgPreset.SEMI_DARK.name))
            }.getOrDefault(SubtitleBgPreset.SEMI_DARK),
            kidsModeEnabled = o.optBoolean("kidsMode", false),
            parentalPin = o.optString("parentalPin", "1234").takeIf { it.length == 4 } ?: "1234",
            newEpisodesNotifications = o.optBoolean("newEpisodesNotify", true),
            forceTvMode = o.optBoolean("forceTvMode", false)
        )
    }.getOrDefault(AppPreferences())

    private fun encodeUserReviews(map: Map<String, UserTitleReview>): String {
        val obj = JSONObject()
        map.forEach { (key, review) ->
            obj.put(
                key,
                JSONObject().apply {
                    put("rating", review.rating)
                    put("note", review.note)
                    put("ts", review.updatedAtMs)
                }
            )
        }
        return obj.toString()
    }

    private fun decodeUserReviews(raw: String): Map<String, UserTitleReview> = runCatching {
        val obj = JSONObject(raw)
        buildMap {
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val item = obj.optJSONObject(k) ?: continue
                put(
                    k,
                    UserTitleReview(
                        titleKey = k,
                        rating = item.optInt("rating", 0).coerceIn(0, 5),
                        note = item.optString("note", ""),
                        updatedAtMs = item.optLong("ts", 0L)
                    )
                )
            }
        }
    }.getOrDefault(emptyMap())

    companion object {
        private val KEY_CONTINUE_WATCHING = stringPreferencesKey("continue_watching_json")
        private val KEY_WATCHLIST = stringPreferencesKey("watchlist_json")
        private val KEY_RECENT_SEARCHES = stringPreferencesKey("recent_searches_json")
        private val KEY_PREFERENCES = stringPreferencesKey("app_preferences_json")
        private val KEY_WATCHED_KEYS = stringPreferencesKey("watched_keys_json")
        private val KEY_WATCHED_TITLES = stringPreferencesKey("watched_titles_json")
        private val KEY_EPISODE_PROGRESS = stringPreferencesKey("episode_progress_json")
        private val KEY_GENRE_COUNTS = stringPreferencesKey("genre_counts_json")
        private val KEY_USER_REVIEWS = stringPreferencesKey("user_reviews_json")

        fun buildEpisodeProgressKey(titleKey: String, subtitle: String?): String {
            val cleanSub = subtitle?.substringBefore("—")?.trim().orEmpty()
            return if (cleanSub.isNotBlank()) "$titleKey::$cleanSub" else titleKey
        }
    }
}
