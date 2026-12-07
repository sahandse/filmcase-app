package com.example.data.repository

import com.example.core.ApiClient
import com.example.core.ApiConstants
import com.example.core.SafeJsonParser
import com.example.data.cache.SimpleDiskCache
import com.example.data.model.AppConfig
import com.example.data.model.Genre
import com.example.data.model.HomeFeed
import com.example.data.model.HomeRow
import com.example.data.model.MediaTitle
import com.example.data.model.PaginatedTitles
import com.example.data.model.PlaybackPayload
import com.example.data.model.RawApiResponse
import kotlinx.coroutines.flow.StateFlow
import java.util.concurrent.ConcurrentHashMap

class FilmCaseRepository(
    private val apiClient: ApiClient,
    private val cache: SimpleDiskCache
) {
    val rawResponses: StateFlow<Map<String, RawApiResponse>> = apiClient.rawResponses

    private val titleCache = ConcurrentHashMap<String, MediaTitle>()

    @Volatile
    var activeSeeAllRow: HomeRow? = null
        private set

    @Volatile
    var activePlaybackPayload: PlaybackPayload? = null
        private set

    fun cacheTitle(title: MediaTitle) {
        titleCache[title.detailKey] = title
        if (title.id.isNotBlank()) titleCache[title.id] = title
        title.slug?.takeIf { it.isNotBlank() }?.let { titleCache[it] = title }
    }

    fun getCachedTitle(key: String): MediaTitle? = titleCache[key]

    fun getAllCachedTitles(): List<MediaTitle> =
        titleCache.values.distinctBy { it.detailKey }

    fun setSeeAllRow(row: HomeRow) {
        activeSeeAllRow = row
        row.items.forEach { cacheTitle(it) }
    }

    fun setPlaybackPayload(payload: PlaybackPayload) {
        activePlaybackPayload = payload
    }

    suspend fun fetchAppConfig(forceRefresh: Boolean = false): Result<AppConfig> {
        if (!forceRefresh) {
            cache.getFresh(CACHE_KEY_CONFIG, ApiConstants.CONFIG_CACHE_TTL_MS)?.let { cached ->
                return Result.success(SafeJsonParser.parseAppConfig(cached))
            }
        }

        val response = apiClient.getRaw(
            pathOrUrl = ApiConstants.ENDPOINT_APP_CONFIG,
            recordKey = ApiConstants.ENDPOINT_APP_CONFIG
        )

        if (response.isSuccessful && response.rawBody.isNotBlank()) {
            cache.put(CACHE_KEY_CONFIG, response.rawBody)
            return Result.success(SafeJsonParser.parseAppConfig(response.rawBody))
        }

        cache.getStale(CACHE_KEY_CONFIG)?.let { stale ->
            return Result.success(SafeJsonParser.parseAppConfig(stale))
        }

        return Result.failure(IllegalStateException(response.errorMessage ?: "خطا در دریافت تنظیمات برنامه"))
    }

    suspend fun fetchHome(): Result<HomeFeed> {
        val response = apiClient.getRaw(
            pathOrUrl = ApiConstants.ENDPOINT_HOME,
            recordKey = ApiConstants.ENDPOINT_HOME
        )
        if (!response.isSuccessful) {
            cache.getStale(CACHE_KEY_HOME)?.let { stale ->
                val cachedFeed = SafeJsonParser.parseHomeFeed(stale)
                cachedFeed.banners.forEach { cacheTitle(it) }
                cachedFeed.rows.forEach { row -> row.items.forEach { cacheTitle(it) } }
                return Result.success(cachedFeed)
            }
            return Result.failure(IllegalStateException(response.errorMessage ?: "خطا در دریافت صفحه اصلی"))
        }
        cache.put(CACHE_KEY_HOME, response.rawBody)
        val feed = SafeJsonParser.parseHomeFeed(response.rawBody)
        feed.banners.forEach { cacheTitle(it) }
        feed.rows.forEach { row -> row.items.forEach { cacheTitle(it) } }
        return Result.success(feed)
    }

    suspend fun fetchGenres(forceRefresh: Boolean = false): Result<List<Genre>> {
        if (!forceRefresh) {
            cache.getFresh(CACHE_KEY_GENRES, ApiConstants.GENRES_CACHE_TTL_MS)?.let { cached ->
                return Result.success(SafeJsonParser.parseGenres(cached))
            }
        }

        val response = apiClient.getRaw(
            pathOrUrl = ApiConstants.ENDPOINT_GENRES,
            recordKey = ApiConstants.ENDPOINT_GENRES
        )

        if (response.isSuccessful && response.rawBody.isNotBlank()) {
            cache.put(CACHE_KEY_GENRES, response.rawBody)
            return Result.success(SafeJsonParser.parseGenres(response.rawBody))
        }

        cache.getStale(CACHE_KEY_GENRES)?.let { stale ->
            return Result.success(SafeJsonParser.parseGenres(stale))
        }

        return Result.failure(IllegalStateException(response.errorMessage ?: "خطا در دریافت ژانرها"))
    }

    suspend fun fetchTitles(
        type: String? = null,
        genre: Genre? = null,
        search: String? = null,
        sort: String? = null,
        audioFilter: String? = null,
        page: Int = 1,
        nextPageUrl: String? = null
    ): Result<PaginatedTitles> {
        val response = if (!nextPageUrl.isNullOrBlank()) {
            apiClient.getRaw(pathOrUrl = nextPageUrl)
        } else {
            val params = linkedMapOf<String, String>()
            if (!type.isNullOrBlank()) params["type"] = type
            if (genre != null) {
                params["genre"] = genre.slug?.takeIf { it.isNotBlank() } ?: genre.id
            }
            if (!search.isNullOrBlank()) {
                params["search"] = search.trim()
                params["q"] = search.trim()
            }
            // The API only understands rating/updated ordering; year and title
            // ordering is applied client-side once the pages are loaded.
            if (!sort.isNullOrBlank() && sort != "year" && sort != "title") {
                params["sort"] = sort
            }
            if (!audioFilter.isNullOrBlank()) {
                when (audioFilter) {
                    "dubbed" -> params["variant"] = "dub"
                    "subtitled" -> params["variant"] = "sub"
                }
            }
            if (page > 1) {
                params["page"] = page.toString()
            }
            val presetKey = when {
                genre == null && search.isNullOrBlank() && sort.isNullOrBlank() &&
                    audioFilter.isNullOrBlank() && page == 1 && type == "movie" ->
                    ApiConstants.ENDPOINT_MOVIES
                genre == null && search.isNullOrBlank() && sort.isNullOrBlank() &&
                    audioFilter.isNullOrBlank() && page == 1 && type == "series" ->
                    ApiConstants.ENDPOINT_SERIES
                else -> null
            }
            apiClient.getRaw(
                pathOrUrl = ApiConstants.ENDPOINT_TITLES,
                queryParams = params,
                recordKey = presetKey
            )
        }

        val cacheKey = "titles_${type.orEmpty()}_${genre?.slug ?: genre?.id.orEmpty()}_${audioFilter.orEmpty()}_${search.orEmpty()}"
        if (!response.isSuccessful) {
            if (nextPageUrl.isNullOrBlank()) {
                cache.getStale(cacheKey)?.let { stale ->
                    val cachedPage = SafeJsonParser.parsePaginatedTitles(
                        raw = stale,
                        requestedPage = page,
                        fallbackType = type
                    )
                    cachedPage.items.forEach { cacheTitle(it) }
                    return Result.success(cachedPage)
                }
            }
            return Result.failure(IllegalStateException(response.errorMessage ?: "خطا در دریافت فهرست عناوین"))
        }
        if (nextPageUrl.isNullOrBlank() && page == 1) {
            cache.put(cacheKey, response.rawBody)
        }

        val paginated = SafeJsonParser.parsePaginatedTitles(
            raw = response.rawBody,
            requestedPage = page,
            fallbackType = type
        )
        paginated.items.forEach { cacheTitle(it) }
        return Result.success(paginated)
    }

    suspend fun fetchTitleDetail(seed: MediaTitle): MediaTitle {
        var current = seed
        val candidates = buildList {
            if (seed.slug != null && seed.slug.isNotBlank()) {
                add("/titles/${seed.slug}")
            }
            if (seed.id.isNotBlank() && seed.id != seed.slug) {
                add("/titles/${seed.id}")
            }
            if (seed.isSeries && seed.id.isNotBlank()) {
                add("/series/${seed.id}")
            } else if (seed.id.isNotBlank()) {
                add("/movies/${seed.id}")
            }
        }.distinct()

        for (path in candidates) {
            val response = apiClient.getRaw(pathOrUrl = path)
            if (response.isSuccessful && response.rawBody.isNotBlank()) {
                val merged = SafeJsonParser.parseSingleTitle(response.rawBody, fallback = current)
                if (merged != null) {
                    current = merged
                    cacheTitle(current)
                    if (current.streams.isNotEmpty() || current.seasons.isNotEmpty() || !current.summary.isNullOrBlank()) {
                        break
                    }
                }
            }
        }

        if (current.isSeries && current.seasons.isEmpty() && current.id.isNotBlank()) {
            val episodePaths = listOf(
                "/titles/${current.id}/seasons",
                "/titles/${current.id}/episodes"
            )
            for (path in episodePaths) {
                val resp = apiClient.getRaw(pathOrUrl = path)
                if (resp.isSuccessful && resp.rawBody.isNotBlank()) {
                    val seasons = SafeJsonParser.parseSeasonsFromRaw(resp.rawBody)
                    if (seasons.isNotEmpty()) {
                        current = current.copy(seasons = seasons)
                        cacheTitle(current)
                        break
                    }
                }
            }
        }

        return current
    }

    suspend fun fetchRelatedTitles(seed: MediaTitle): List<MediaTitle> {
        if (seed.related.isNotEmpty()) {
            seed.related.forEach { cacheTitle(it) }
            return seed.related
        }
        val contentType = if (seed.isSeries) "series" else "movie"
        val firstGenre = seed.genres.firstOrNull()?.let { Genre(id = it, slug = null, name = it) }
        val result = fetchTitles(type = contentType, genre = firstGenre, page = 1)
            .getOrNull()
            ?.items
            ?.filterNot { it.detailKey == seed.detailKey }
            ?.take(12)
            .orEmpty()
        if (result.isNotEmpty()) return result

        return fetchTitles(type = contentType, page = 1)
            .getOrNull()
            ?.items
            ?.filterNot { it.detailKey == seed.detailKey }
            ?.take(12)
            .orEmpty()
    }

    suspend fun fetchRawForDebug(pathOrUrl: String): RawApiResponse {
        val clean = pathOrUrl.trim().ifBlank { ApiConstants.ENDPOINT_APP_CONFIG }
        return apiClient.getRaw(pathOrUrl = clean, recordKey = clean)
    }

    suspend fun clearCache() {
        cache.clearAll()
    }

    companion object {
        private const val CACHE_KEY_CONFIG = "app_config"
        private const val CACHE_KEY_GENRES = "genres"
        private const val CACHE_KEY_HOME = "home_feed"
    }
}
