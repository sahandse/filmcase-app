package com.example.core

import com.example.data.model.AppConfig
import com.example.data.model.EpisodeItem
import com.example.data.model.Genre
import com.example.data.model.HomeFeed
import com.example.data.model.HomeRow
import com.example.data.model.MediaTitle
import com.example.data.model.PaginatedTitles
import com.example.data.model.PersonCredit
import com.example.data.model.SeasonItem
import com.example.data.model.StreamSource
import com.example.data.model.SubtitleTrack
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener

object SafeJsonParser {

    fun prettyPrint(raw: String): String {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) return ""
        return try {
            when (val parsed = JSONTokener(trimmed).nextValue()) {
                is JSONObject -> parsed.toString(2)
                is JSONArray -> parsed.toString(2)
                else -> trimmed
            }
        } catch (_: Exception) {
            trimmed
        }
    }

    fun resolveUrl(raw: String?): String? {
        val value = raw?.trim()?.takeIf { it.isNotEmpty() && !it.equals("null", ignoreCase = true) }
            ?: return null
        return when {
            value.startsWith("http://", ignoreCase = true) ||
                value.startsWith("https://", ignoreCase = true) -> value
            value.startsWith("//") -> "https:$value"
            value.startsWith("/") -> "${ApiConstants.BASE_HOST}$value"
            else -> "${ApiConstants.BASE_HOST}/$value"
        }
    }

    fun parseAppConfig(raw: String): AppConfig {
        val root = parseRootObject(raw) ?: return AppConfig()
        val obj = unwrapPrimaryObject(root, listOf("data", "config", "app", "settings", "result"))
        val androidObj = obj.optJSONObject("android")
            ?: obj.optJSONObject("mobile")
            ?: obj.optJSONObject("version_info")

        fun pickStr(vararg keys: String): String? =
            androidObj?.firstString(*keys) ?: obj.firstString(*keys) ?: root.firstString(*keys)

        fun pickBool(vararg keys: String): Boolean? =
            androidObj?.firstBoolean(*keys) ?: obj.firstBoolean(*keys) ?: root.firstBoolean(*keys)

        fun pickInt(vararg keys: String): Int? =
            androidObj?.firstInt(*keys) ?: obj.firstInt(*keys) ?: root.firstInt(*keys)

        return AppConfig(
            appName = pickStr("app_name", "name", "site_name", "title"),
            latestVersion = pickStr("latest_version", "current_version", "version", "version_name"),
            minVersion = pickStr("min_version", "minimum_version", "required_version"),
            minVersionCode = pickInt("min_version_code", "minimum_version_code", "required_build"),
            forceUpdate = pickBool(
                "force_update",
                "is_force_update",
                "forceUpdate",
                "mandatory_update",
                "require_update",
                "must_update"
            ) ?: false,
            updateMessage = pickStr(
                "update_message",
                "force_update_message",
                "message",
                "changelog",
                "description"
            ),
            updateUrl = resolveUrl(
                pickStr("update_url", "download_url", "store_url", "apk_url", "link", "url")
            ),
            maintenanceMode = pickBool("maintenance", "maintenance_mode", "is_maintenance") ?: false,
            maintenanceMessage = pickStr("maintenance_message")
        )
    }

    fun parseGenres(raw: String): List<Genre> {
        val array = extractArray(
            raw,
            listOf("genres", "data", "items", "results", "categories", "list")
        ) ?: return emptyList()

        val result = mutableListOf<Genre>()
        val seen = mutableSetOf<String>()
        for (i in 0 until array.length()) {
            val item = array.opt(i)
            val genre = when (item) {
                is JSONObject -> {
                    val name = item.firstString("name_fa", "title_fa", "fa_name", "name", "title", "label")
                    val slug = item.firstString("slug", "key", "code")
                    val id = item.firstString("id", "_id") ?: slug ?: name ?: i.toString()
                    if (!name.isNullOrBlank()) Genre(id = id, slug = slug, name = name) else null
                }
                is String -> {
                    val clean = item.trim()
                    if (clean.isNotEmpty()) Genre(id = clean, slug = clean, name = clean) else null
                }
                else -> null
            }
            if (genre != null && seen.add(genre.name.lowercase())) {
                result.add(genre)
            }
        }
        return result
    }

    fun parseHomeFeed(raw: String): HomeFeed {
        val root = parseRootObject(raw)
        if (root == null) {
            val arr = parseRootArray(raw) ?: return HomeFeed()
            val titles = parseTitleArray(arr)
            return if (titles.isNotEmpty()) {
                HomeFeed(
                    banners = titles.take(5),
                    rows = listOf(HomeRow(id = "featured", title = "برگزیده‌ها", items = titles))
                )
            } else {
                HomeFeed()
            }
        }

        val container = unwrapPrimaryObject(root, listOf("data", "result", "home", "payload"))

        val bannerArr = container.firstArray(
            "banners", "sliders", "slider", "hero", "heroes", "featured",
            "spotlight", "carousel", "top_banners", "slides"
        )
        // The API exposes the featured hero as a single object named `spotlight`.
        val banners = bannerArr?.let { parseTitleArray(it) }.orEmpty().ifEmpty {
            container.optJSONObject("spotlight")?.let { spotlight ->
                val candidate = spotlight.optJSONObject("title") ?: spotlight
                parseSingleTitle(candidate.toString())?.let { listOf(it) }.orEmpty()
            }.orEmpty()
        }

        val rows = mutableListOf<HomeRow>()
        val rowArray = container.firstArray(
            "rows", "sections", "rails", "collections", "lists",
            "carousels", "blocks", "categories", "shelves"
        )
        if (rowArray != null) {
            for (i in 0 until rowArray.length()) {
                val rowObj = rowArray.optJSONObject(i) ?: continue
                parseHomeRowObject(rowObj, i)?.let { if (it.items.isNotEmpty()) rows.add(it) }
            }
        }

        if (rows.isEmpty()) {
            val ignoredKeys = setOf(
                "banners", "sliders", "slider", "hero", "heroes", "featured",
                "spotlight", "carousel", "top_banners", "slides",
                "meta", "links", "pagination", "status", "success", "message", "genres",
                // Episode rows expose episode ids, not title ids, so they break
                // navigation and artwork when rendered as title cards.
                "latest_episodes", "latest"
            )
            val keys = container.keys()
            var index = 0
            while (keys.hasNext()) {
                val key = keys.next()
                if (key.lowercase() in ignoredKeys) continue
                val value = container.opt(key)
                when (value) {
                    is JSONArray -> {
                        val items = parseTitleArray(value)
                        if (items.isNotEmpty()) {
                            rows.add(
                                HomeRow(
                                    id = key,
                                    title = humanizeRowKey(key),
                                    slug = key,
                                    typeFilter = inferTypeFromKey(key),
                                    items = items
                                )
                            )
                            index++
                        }
                    }
                    is JSONObject -> {
                        parseHomeRowObject(value, index, fallbackKey = key)?.let {
                            if (it.items.isNotEmpty()) {
                                rows.add(it)
                                index++
                            }
                        }
                    }
                }
            }
        }

        parseLatestEpisodesRow(container)?.let { rows.add(it) }

        val effectiveBanners = if (banners.isNotEmpty()) {
            banners
        } else {
            rows.firstOrNull()?.items?.take(5).orEmpty()
        }

        return HomeFeed(banners = effectiveBanners, rows = rows)
    }

    /**
     * Builds a "latest episodes" rail from episode objects. Each episode carries a
     * nested parent `title` (slug/name), so the card navigates to the series page
     * instead of an episode id that the detail endpoint does not know.
     */
    private fun parseLatestEpisodesRow(container: JSONObject): HomeRow? {
        val episodes = container.optJSONArray("latest_episodes") ?: return null
        val items = mutableListOf<MediaTitle>()
        for (i in 0 until episodes.length()) {
            val episode = episodes.optJSONObject(i) ?: continue
            val parent = episode.optJSONObject("title") ?: continue
            val slug = parent.optString("slug").takeIf { it.isNotBlank() } ?: continue
            val name = parent.optString("name").takeIf { it.isNotBlank() } ?: slug
            val still = episode.optString("still_url").takeIf { it.isNotBlank() }
            val label = episode.optString("label").takeIf { it.isNotBlank() }
            val episodeName = episode.optString("name").takeIf { it.isNotBlank() }
            items.add(
                MediaTitle(
                    id = slug,
                    slug = slug,
                    titleFa = name,
                    type = parent.optString("type").takeIf { it.isNotBlank() } ?: "series",
                    posterUrl = still,
                    backdropUrl = still,
                    summary = listOfNotNull(label, episodeName).joinToString(" — ").ifBlank { null }
                )
            )
        }
        val distinct = items.distinctBy { it.detailKey }
        if (distinct.isEmpty()) return null
        return HomeRow(
            id = "latest_episodes",
            title = "قسمت‌های تازه",
            slug = "latest_episodes",
            typeFilter = "series",
            items = distinct
        )
    }

    fun parsePaginatedTitles(
        raw: String,
        requestedPage: Int,
        fallbackType: String? = null
    ): PaginatedTitles {
        val root = parseRootObject(raw)
        if (root == null) {
            val arr = parseRootArray(raw)
            val items = arr?.let { parseTitleArray(it, fallbackType) }.orEmpty()
            return PaginatedTitles(items = items, currentPage = requestedPage, hasMore = false)
        }

        val dataObj = root.optJSONObject("data")
        val itemsArr = root.firstArray("items", "results", "titles", "movies", "series", "data", "list")
            ?: dataObj?.firstArray("items", "results", "titles", "movies", "series", "data", "list")
            ?: findFirstTitleLikeArray(dataObj ?: root)

        val items = itemsArr?.let { parseTitleArray(it, fallbackType) }.orEmpty()

        val metaObj = root.optJSONObject("meta")
            ?: dataObj?.optJSONObject("meta")
            ?: root.optJSONObject("pagination")
            ?: dataObj?.optJSONObject("pagination")
        val linksObj = root.optJSONObject("links") ?: dataObj?.optJSONObject("links")

        val nextUrl = resolveUrl(
            linksObj?.firstString("next", "next_page_url", "next_url")
                ?: metaObj?.firstString("next_page_url", "next", "next_url")
                ?: dataObj?.firstString("next_page_url", "next", "next_url")
                ?: root.firstString("next_page_url", "next", "next_url")
        )

        val currentPage = metaObj?.firstInt("current_page", "page")
            ?: dataObj?.firstInt("current_page", "page")
            ?: root.firstInt("current_page", "page")
            ?: requestedPage

        val lastPage = metaObj?.firstInt("last_page", "total_pages", "pages", "page_count")
            ?: dataObj?.firstInt("last_page", "total_pages", "pages", "page_count")
            ?: root.firstInt("last_page", "total_pages", "pages", "page_count")

        val explicitHasMore = metaObj?.firstBoolean("has_more", "hasMore", "has_next", "hasNext")
            ?: dataObj?.firstBoolean("has_more", "hasMore", "has_next", "hasNext")
            ?: root.firstBoolean("has_more", "hasMore", "has_next", "hasNext")

        val hasMore = when {
            nextUrl != null -> true
            explicitHasMore != null -> explicitHasMore
            lastPage != null -> currentPage < lastPage
            else -> false
        }

        return PaginatedTitles(
            items = items,
            currentPage = currentPage,
            nextPageUrl = nextUrl,
            hasMore = hasMore && items.isNotEmpty()
        )
    }

    fun parseSingleTitle(raw: String, fallback: MediaTitle? = null): MediaTitle? {
        val root = parseRootObject(raw) ?: return fallback
        val obj = unwrapPrimaryObject(root, listOf("data", "title", "item", "movie", "series", "result"))
        val parsed = parseTitleObject(obj, fallbackType = fallback?.type) ?: return fallback
        return if (fallback == null) parsed else mergeTitles(fallback, parsed)
    }

    fun parseSeasonsFromRaw(raw: String): List<SeasonItem> {
        val root = parseRootObject(raw)
        if (root != null) {
            val container = unwrapPrimaryObject(root, listOf("data", "result"))
            val seasons = extractSeasons(container)
            if (seasons.isNotEmpty()) return seasons
        }
        val arr = extractArray(raw, listOf("seasons", "episodes", "data", "items", "results"))
            ?: return emptyList()
        val parsedSeasons = parseSeasonArray(arr)
        if (parsedSeasons.isNotEmpty()) return parsedSeasons
        val flatEpisodes = parseEpisodeArray(arr, defaultSeason = 1)
        return if (flatEpisodes.isNotEmpty()) {
            flatEpisodes.groupBy { it.seasonNumber }.toSortedMap().map { (seasonNum, eps) ->
                SeasonItem(
                    id = "season_$seasonNum",
                    seasonNumber = seasonNum,
                    title = "فصل $seasonNum",
                    episodes = eps.sortedBy { it.episodeNumber }
                )
            }
        } else {
            emptyList()
        }
    }

    private fun mergeTitles(base: MediaTitle, detail: MediaTitle): MediaTitle {
        return MediaTitle(
            id = detail.id.ifBlank { base.id },
            slug = detail.slug ?: base.slug,
            titleFa = detail.titleFa ?: base.titleFa,
            titleEn = detail.titleEn ?: base.titleEn,
            type = detail.type ?: base.type,
            posterUrl = detail.posterUrl ?: base.posterUrl,
            backdropUrl = detail.backdropUrl ?: base.backdropUrl,
            year = detail.year ?: base.year,
            rating = detail.rating ?: base.rating,
            duration = detail.duration ?: base.duration,
            country = detail.country ?: base.country,
            summary = detail.summary ?: base.summary,
            genres = detail.genres.ifEmpty { base.genres },
            isDubbed = detail.isDubbed || base.isDubbed,
            hasSubtitle = detail.hasSubtitle || base.hasSubtitle,
            trailerUrl = detail.trailerUrl ?: base.trailerUrl,
            cast = detail.cast.ifEmpty { base.cast },
            related = detail.related.ifEmpty { base.related },
            streams = detail.streams.ifEmpty { base.streams },
            subtitles = detail.subtitles.ifEmpty { base.subtitles },
            seasons = detail.seasons.ifEmpty { base.seasons },
            rawJson = detail.rawJson ?: base.rawJson
        )
    }

    private fun parseHomeRowObject(
        obj: JSONObject,
        index: Int,
        fallbackKey: String? = null
    ): HomeRow? {
        val itemsArr = obj.firstArray("items", "titles", "movies", "series", "data", "results", "list", "content")
            ?: return null
        val inferredType = obj.firstString("type", "content_type", "media_type")
            ?: fallbackKey?.let { inferTypeFromKey(it) }
        val items = parseTitleArray(itemsArr, inferredType)
        if (items.isEmpty()) return null

        val title = obj.firstString("title_fa", "title", "name_fa", "name", "label", "heading")
            ?: fallbackKey?.let { humanizeRowKey(it) }
            ?: "مجموعه ${index + 1}"
        val slug = obj.firstString("slug", "key") ?: fallbackKey
        val id = obj.firstString("id", "_id") ?: slug ?: "row_$index"
        val seeAll = resolveUrl(obj.firstString("see_all_url", "more_url", "url", "endpoint", "link"))
        val genreFilter = obj.firstString("genre", "genre_slug", "genre_id")

        return HomeRow(
            id = id,
            title = title,
            slug = slug,
            typeFilter = inferredType,
            genreFilter = genreFilter,
            seeAllUrl = seeAll,
            items = items
        )
    }

    private fun parseTitleArray(array: JSONArray, fallbackType: String? = null): List<MediaTitle> {
        val list = mutableListOf<MediaTitle>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            parseTitleObject(obj, fallbackType)?.let { list.add(it) }
        }
        return list
    }

    fun parseTitleObject(
        rawObj: JSONObject,
        fallbackType: String? = null,
        includeRelated: Boolean = true
    ): MediaTitle? {
        val nestedTarget = rawObj.optJSONObject("title")
            ?: rawObj.optJSONObject("item")
            ?: rawObj.optJSONObject("media")
            ?: rawObj.optJSONObject("movie")
            ?: rawObj.optJSONObject("series")

        val obj = nestedTarget ?: rawObj

        fun str(vararg keys: String): String? =
            obj.firstString(*keys) ?: rawObj.firstString(*keys)

        val titleFa = str("title_fa", "fa_title", "persian_title", "name_fa", "title", "name", "headline")
        val titleEn = str("title_en", "en_title", "english_title", "original_title", "original_name", "en_name", "subtitle")

        val posterUrl = resolveUrl(
            str(
                "poster", "poster_url", "poster_path", "image", "image_url",
                "cover", "cover_url", "thumb", "thumbnail", "thumbnail_url", "vertical_poster"
            )
        )
        val backdropUrl = resolveUrl(
            str(
                "backdrop", "backdrop_url", "backdrop_path", "banner", "banner_url",
                "landscape", "landscape_image", "cover_landscape", "wide_image", "background", "bg_image"
            )
        )

        val id = str("id", "_id", "title_id", "media_id", "tmdb_id")
            ?: str("slug")
            ?: titleFa?.hashCode()?.toString()
            ?: return null

        val slug = str("slug", "url_slug")
        val type = str("type", "media_type", "content_type", "kind") ?: fallbackType
        val year = str("year", "release_year", "production_year", "published_year")
            ?: str("release_date", "released_at")?.take(4)?.takeIf { it.all(Char::isDigit) }
        val rating = str("imdb_rating", "imdb", "imdb_rate", "rating", "rate", "score", "vote_average")
        val duration = str("duration", "runtime", "length", "time")
        val country = str("country", "countries", "origin_country")
        val summary = str("summary", "description", "plot", "overview", "story", "synopsis", "body", "excerpt")
        val trailerUrl = resolveUrl(
            str("trailer_url", "trailer", "preview_url", "teaser_url", "trailer_link")
        )

        val genres = extractGenresFromObject(obj).ifEmpty { extractGenresFromObject(rawObj) }
        val cast = extractCast(obj).ifEmpty { extractCast(rawObj) }
        val related = if (includeRelated) {
            extractRelated(obj, fallbackType).ifEmpty { extractRelated(rawObj, fallbackType) }
        } else {
            emptyList()
        }
        val streams = (extractStreams(obj) + extractStreams(rawObj)).distinctBy { it.url }
        val subtitles = (extractSubtitles(obj) + extractSubtitles(rawObj)).distinctBy { it.url }
        val seasons = extractSeasons(obj).ifEmpty { extractSeasons(rawObj) }

        val explicitDubbed = obj.firstBoolean(
            "is_dubbed", "has_dub", "has_dubbed", "dubbed", "dub", "farsi_dub", "persian_dub", "is_farsi_dub"
        ) ?: rawObj.firstBoolean(
            "is_dubbed", "has_dub", "has_dubbed", "dubbed", "dub", "farsi_dub"
        )
        val explicitSubbed = obj.firstBoolean(
            "has_subtitle", "is_subtitled", "has_sub", "subtitled", "sub", "farsi_sub", "persian_sub", "has_farsi_sub"
        ) ?: rawObj.firstBoolean(
            "has_subtitle", "is_subtitled", "has_sub", "subtitled", "sub", "farsi_sub"
        )

        val audioTextHint = listOfNotNull(
            str("audio_type", "language", "lang", "dub_status", "subtitle_status", "badge", "label", "version_type"),
            titleFa,
            summary?.take(80)
        ).joinToString(" ").lowercase()

        val inferredDubbed = explicitDubbed ?: (
            streams.any { it.isDubbed } ||
                audioTextHint.contains("دوبله") ||
                audioTextHint.contains("dubbed") ||
                audioTextHint.contains("farsi_dub")
            )
        val inferredSubbed = explicitSubbed ?: (
            subtitles.isNotEmpty() ||
                streams.any { it.isSubtitled } ||
                audioTextHint.contains("زیرنویس") ||
                audioTextHint.contains("subbed") ||
                audioTextHint.contains("subtitled") ||
                audioTextHint.contains("hardsub") ||
                audioTextHint.contains("softsub")
            )

        if (titleFa == null && titleEn == null && posterUrl == null && backdropUrl == null) {
            return null
        }

        return MediaTitle(
            id = id,
            slug = slug,
            titleFa = titleFa,
            titleEn = titleEn,
            type = type,
            posterUrl = posterUrl,
            backdropUrl = backdropUrl,
            year = year,
            rating = rating,
            duration = duration,
            country = country,
            summary = summary,
            genres = genres,
            isDubbed = inferredDubbed,
            hasSubtitle = inferredSubbed,
            trailerUrl = trailerUrl,
            cast = cast,
            related = related,
            streams = streams,
            subtitles = subtitles,
            seasons = seasons,
            rawJson = rawObj.toString()
        )
    }

    private fun extractCast(obj: JSONObject): List<PersonCredit> {
        val out = mutableListOf<PersonCredit>()
        val seen = mutableSetOf<String>()

        fun addPerson(name: String?, role: String?, avatar: String?) {
            val clean = name?.trim()?.takeIf { it.isNotEmpty() } ?: return
            if (seen.add(clean.lowercase())) {
                out.add(PersonCredit(name = clean, role = role, avatarUrl = resolveUrl(avatar)))
            }
        }

        // Director(s)
        when (val dirNode = obj.opt("director") ?: obj.opt("directors")) {
            is String -> dirNode.split(",", "،").forEach { addPerson(it, "کارگردان", null) }
            is JSONObject -> addPerson(
                dirNode.firstString("name_fa", "name", "title"),
                "کارگردان",
                dirNode.firstString("avatar", "photo", "image", "profile_path")
            )
            is JSONArray -> {
                for (i in 0 until dirNode.length()) {
                    when (val d = dirNode.opt(i)) {
                        is String -> addPerson(d, "کارگردان", null)
                        is JSONObject -> addPerson(
                            d.firstString("name_fa", "name", "title"),
                            "کارگردان",
                            d.firstString("avatar", "photo", "image", "profile_path")
                        )
                    }
                }
            }
        }

        // Actors / Cast
        val castArr = obj.firstArray("cast", "actors", "stars", "people", "crew")
            ?: obj.optJSONObject("credits")?.firstArray("cast", "actors")
        if (castArr != null) {
            for (i in 0 until castArr.length()) {
                when (val entry = castArr.opt(i)) {
                    is String -> addPerson(entry, "بازیگر", null)
                    is JSONObject -> addPerson(
                        entry.firstString("name_fa", "name", "full_name", "title"),
                        entry.firstString("role", "character", "job", "type") ?: "بازیگر",
                        entry.firstString("avatar", "photo", "image", "profile_path", "picture")
                    )
                }
            }
        } else {
            obj.firstString("actors", "stars", "cast_text")
                ?.split(",", "،")
                ?.forEach { addPerson(it, "بازیگر", null) }
        }
        return out
    }

    private fun extractRelated(obj: JSONObject, fallbackType: String?): List<MediaTitle> {
        val arr = obj.firstArray("related", "similar", "recommendations", "suggested", "related_titles")
            ?: return emptyList()
        val list = mutableListOf<MediaTitle>()
        for (i in 0 until arr.length()) {
            val itemObj = arr.optJSONObject(i) ?: continue
            parseTitleObject(itemObj, fallbackType = fallbackType, includeRelated = false)?.let {
                list.add(it)
            }
        }
        return list
    }

    private fun extractGenresFromObject(obj: JSONObject): List<String> {
        val out = mutableListOf<String>()
        val arr = obj.firstArray("genres", "categories", "tags")
        if (arr != null) {
            for (i in 0 until arr.length()) {
                when (val g = arr.opt(i)) {
                    is JSONObject -> g.firstString("name_fa", "title_fa", "name", "title", "label")?.let { out.add(it) }
                    is String -> g.trim().takeIf { it.isNotEmpty() }?.let { out.add(it) }
                }
            }
        } else {
            obj.firstString("genre", "genres_text", "category")?.split(",", "،", "|")
                ?.map { it.trim() }
                ?.filter { it.isNotEmpty() }
                ?.let { out.addAll(it) }
        }
        return out.distinct()
    }

    private fun extractStreams(
        obj: JSONObject,
        inheritedDubbed: Boolean? = null,
        inheritedSubbed: Boolean? = null,
        inheritedHint: String? = null
    ): List<StreamSource> {
        val result = mutableListOf<StreamSource>()
        val seenUrls = mutableSetOf<String>()

        fun detectDub(text: String): Boolean {
            val t = text.lowercase()
            return t == "dub" || t == "dubbed" || t == "farsi" ||
                t.contains("دوبله") ||
                t.contains("دوزبانه") ||
                t.contains("dubbed") ||
                t.contains("farsi_dub") ||
                t.contains("persian_dub") ||
                t.contains("fa_dub") ||
                t.contains("doble") ||
                t.contains(".dub.") ||
                t.contains("_dub") ||
                t.contains("-dub") ||
                t.contains("/dub/") ||
                t.contains("/dubbed/")
        }

        fun detectSub(text: String): Boolean {
            val t = text.lowercase()
            return t == "sub" || t == "subbed" || t == "subtitled" || t == "hardsub" || t == "softsub" ||
                t.contains("زیرنویس") ||
                t.contains("هاردساب") ||
                t.contains("سافت") ||
                t.contains("چسبیده") ||
                t.contains("دوزبانه") ||
                t.contains("hardsub") ||
                t.contains("softsub") ||
                t.contains("subbed") ||
                t.contains("subtitled") ||
                t.contains("zirnevis") ||
                t.contains("farsi_sub") ||
                t.contains("persian_sub") ||
                t.contains("fa_sub") ||
                t.contains(".sub.") ||
                t.contains("_sub") ||
                t.contains("-sub") ||
                t.contains("/sub/") ||
                t.contains("/subbed/") ||
                t.contains("/subtitled/")
        }

        fun addIfMedia(
            label: String,
            rawUrl: String?,
            quality: String? = null,
            explicitDubbed: Boolean? = null,
            explicitSubbed: Boolean? = null,
            audioHint: String? = null,
            fileSize: String? = null
        ) {
            val resolved = resolveUrl(rawUrl) ?: return
            if (!looksLikeStreamUrl(resolved)) return
            if (seenUrls.add(resolved)) {
                val format = when {
                    resolved.contains(".m3u8", ignoreCase = true) -> "HLS"
                    resolved.contains(".mpd", ignoreCase = true) -> "DASH"
                    resolved.contains(".mp4", ignoreCase = true) -> "MP4"
                    resolved.contains(".mkv", ignoreCase = true) -> "MKV"
                    else -> null
                }
                val combined = listOfNotNull(label, quality, audioHint, inheritedHint, resolved).joinToString(" ")
                val isDub = explicitDubbed ?: inheritedDubbed ?: detectDub(combined)
                val isSub = explicitSubbed ?: inheritedSubbed ?: detectSub(combined)
                val tag = when {
                    isDub && isSub -> "دوبله و زیرنویس"
                    isDub -> "دوبله فارسی"
                    isSub -> "زیرنویس فارسی"
                    else -> null
                }
                result.add(
                    StreamSource(
                        label = label.ifBlank { quality ?: format ?: "پخش اصلی" },
                        url = resolved,
                        quality = quality,
                        format = format,
                        isDubbed = isDub,
                        isSubtitled = isSub,
                        audioTag = tag,
                        fileSize = fileSize
                    )
                )
            }
        }

        fun parseStreamNode(
            node: Any?,
            defaultLabel: String,
            parentHint: String? = null,
            parentDubbed: Boolean? = null,
            parentSubbed: Boolean? = null,
            depth: Int = 0
        ) {
            if (node == null || depth > 4) return
            when (node) {
                is String -> {
                    addIfMedia(
                        label = defaultLabel,
                        rawUrl = node,
                        quality = defaultLabel.takeIf { it.any(Char::isDigit) },
                        explicitDubbed = parentDubbed,
                        explicitSubbed = parentSubbed,
                        audioHint = parentHint
                    )
                }
                is JSONArray -> {
                    for (i in 0 until node.length()) {
                        parseStreamNode(
                            node = node.opt(i),
                            defaultLabel = if (defaultLabel.isNotBlank()) defaultLabel else "کیفیت ${i + 1}",
                            parentHint = parentHint,
                            parentDubbed = parentDubbed,
                            parentSubbed = parentSubbed,
                            depth = depth + 1
                        )
                    }
                }
                is JSONObject -> {
                    val quality = node.firstString("quality", "resolution", "bitrate")
                    val fileSize = node.firstString("file_size", "size", "volume")
                    val nodeTitle = node.firstString("label", "title", "name", "box_title", "header")
                    val nodeAudioHint = listOfNotNull(
                        parentHint,
                        nodeTitle,
                        node.firstString("audio", "audio_type", "language", "lang", "type", "note", "version", "version_type", "dub_status", "subtitle_status", "category")
                    ).joinToString(" ").takeIf { it.isNotBlank() }

                    val ownDub = node.firstBoolean("is_dubbed", "dubbed", "has_dub", "farsi_dub", "persian_dub")
                    val ownSub = node.firstBoolean("is_subtitled", "subtitled", "has_sub", "has_subtitle", "hardsub", "softsub", "farsi_sub")

                    val hintDub = ownDub ?: parentDubbed ?: nodeAudioHint?.let { if (detectDub(it)) true else null }
                    val hintSub = ownSub ?: parentSubbed ?: nodeAudioHint?.let { if (detectSub(it)) true else null }

                    val label = nodeTitle ?: quality ?: defaultLabel

                    // 1. Direct media URL on this object
                    val directUrl = node.firstString(
                        "url", "src", "link", "file", "file_url",
                        "stream_url", "hls_url", "m3u8_url", "video_url",
                        "play_url", "download_url", "direct_url", "direct_link", "path"
                    )
                    if (directUrl != null) {
                        addIfMedia(
                            label = label,
                            rawUrl = directUrl,
                            quality = quality,
                            explicitDubbed = hintDub,
                            explicitSubbed = hintSub,
                            audioHint = nodeAudioHint,
                            fileSize = fileSize
                        )
                    }

                    // 2. Dedicated dubbed/subtitled direct URL fields on the same object
                    val dubDirectKeys = listOf("dubbed_url", "dub_url", "farsi_dub_url", "persian_dub_url", "play_dub", "dub_link", "dubbed_link")
                    for (dk in dubDirectKeys) {
                        val v = node.opt(dk)
                        if (v is String) {
                            addIfMedia(
                                label = quality ?: nodeTitle ?: "دوبله فارسی",
                                rawUrl = v,
                                quality = quality,
                                explicitDubbed = true,
                                explicitSubbed = false,
                                audioHint = "دوبله فارسی",
                                fileSize = fileSize
                            )
                        } else if (v is JSONObject || v is JSONArray) {
                            parseStreamNode(v, quality ?: "دوبله فارسی", "دوبله فارسی", true, false, depth + 1)
                        }
                    }

                    val subDirectKeys = listOf("subtitled_url", "sub_url", "hardsub_url", "softsub_url", "farsi_sub_url", "play_sub", "sub_link", "subtitled_link")
                    for (sk in subDirectKeys) {
                        val v = node.opt(sk)
                        if (v is String) {
                            addIfMedia(
                                label = quality ?: nodeTitle ?: "زیرنویس فارسی",
                                rawUrl = v,
                                quality = quality,
                                explicitDubbed = false,
                                explicitSubbed = true,
                                audioHint = "زیرنویس فارسی",
                                fileSize = fileSize
                            )
                        } else if (v is JSONObject || v is JSONArray) {
                            parseStreamNode(v, quality ?: "زیرنویس فارسی", "زیرنویس فارسی", false, true, depth + 1)
                        }
                    }

                    // 3. Nested box / container lists inside this object (e.g. {"title": "دوبله فارسی", "links": [...]})
                    val nestedContainerKeys = listOf(
                        "links", "streams", "sources", "qualities", "files", "items",
                        "videos", "downloads", "download_links", "play_links", "watch_links",
                        "media_files", "versions", "boxes", "download_boxes", "audio_versions",
                        "dubbed", "dub", "farsi_dub", "persian_dub", "dubbed_links", "dub_links",
                        "dubbed_streams", "dub_streams", "dubbed_downloads", "dubbed_files", "dubbed_qualities",
                        "subtitled", "sub", "subbed", "hardsub", "softsub", "farsi_sub", "persian_sub",
                        "subtitled_links", "sub_links", "subtitled_streams", "sub_streams",
                        "subtitled_downloads", "subtitled_files", "subtitled_qualities"
                    )
                    var foundNested = false
                    for (nk in nestedContainerKeys) {
                        val child = node.opt(nk) ?: continue
                        if (child is JSONArray || child is JSONObject) {
                            foundNested = true
                            val keyIsDub = detectDub(nk)
                            val keyIsSub = detectSub(nk)
                            val childDub = if (keyIsDub) true else hintDub
                            val childSub = if (keyIsSub) true else hintSub
                            val childHint = listOfNotNull(nodeAudioHint, nk).joinToString(" ")
                            parseStreamNode(
                                node = child,
                                defaultLabel = if (nk.any(Char::isDigit)) nk else "",
                                parentHint = childHint,
                                parentDubbed = childDub,
                                parentSubbed = childSub,
                                depth = depth + 1
                            )
                        }
                    }

                    // 4. Generic key-value map (e.g. {"1080p": "https://...", "720p": {...}} or {"dubbed": [...], "subtitled": [...]})
                    if (directUrl == null && !foundNested) {
                        val mapKeys = node.keys()
                        while (mapKeys.hasNext()) {
                            val k = mapKeys.next()
                            if (k.equals("subtitles", ignoreCase = true) ||
                                k.equals("captions", ignoreCase = true) ||
                                k.equals("poster", ignoreCase = true) ||
                                k.equals("backdrop", ignoreCase = true) ||
                                k.equals("thumbnail", ignoreCase = true) ||
                                k.equals("trailer", ignoreCase = true) ||
                                k.equals("trailer_url", ignoreCase = true)
                            ) continue
                            val v = node.opt(k)
                            if (v is String || v is JSONObject || v is JSONArray) {
                                val keyDub = if (detectDub(k)) true else hintDub
                                val keySub = if (detectSub(k)) true else hintSub
                                parseStreamNode(
                                    node = v,
                                    defaultLabel = k,
                                    parentHint = listOfNotNull(nodeAudioHint, k).joinToString(" "),
                                    parentDubbed = keyDub,
                                    parentSubbed = keySub,
                                    depth = depth + 1
                                )
                            }
                        }
                    }
                }
            }
        }

        // Single direct stream keys
        val singleKeys = listOf(
            "hls_url" to "HLS",
            "m3u8_url" to "HLS",
            "m3u8" to "HLS",
            "stream_url" to "پخش آنلاین",
            "video_url" to "پخش اصلی",
            "play_url" to "پخش اصلی",
            "file_url" to "فایل ویدیو",
            "direct_url" to "لینک مستقیم",
            "direct_link" to "لینک مستقیم",
            "mp4_url" to "MP4",
            "mp4" to "MP4",
            "stream" to "پخش آنلاین",
            "video" to "پخش اصلی",
            "src" to "پخش اصلی"
        )
        for ((key, defaultLabel) in singleKeys) {
            val value = obj.opt(key) ?: continue
            parseStreamNode(value, defaultLabel, inheritedHint, inheritedDubbed, inheritedSubbed, depth = 0)
        }

        // Dedicated single dubbed/subtitled URL keys on the root movie/episode object
        val rootDubKeys = listOf("dubbed_url", "dub_url", "farsi_dub_url", "persian_dub_url", "play_dub", "dub_link", "dubbed_link")
        for (dk in rootDubKeys) {
            val value = obj.opt(dk) ?: continue
            parseStreamNode(value, "دوبله فارسی", "دوبله فارسی", true, false, depth = 0)
        }
        val rootSubKeys = listOf("subtitled_url", "sub_url", "hardsub_url", "softsub_url", "farsi_sub_url", "play_sub", "sub_link", "subtitled_link")
        for (sk in rootSubKeys) {
            val value = obj.opt(sk) ?: continue
            parseStreamNode(value, "زیرنویس فارسی", "زیرنویس فارسی", false, true, depth = 0)
        }

        // Array/Object containers (general + dubbed-specific + subtitled-specific + grouped boxes)
        val listKeys = listOf(
            "streams", "sources", "videos", "qualities", "links",
            "play_links", "watch_links", "files", "media_files", "download_links", "downloads",
            "download_boxes", "boxes", "versions", "audio_versions",
            "dubbed", "farsi_dub", "persian_dub", "dubbed_links", "dub_links",
            "dubbed_streams", "dub_streams", "dubbed_downloads", "dubbed_files", "dubbed_qualities",
            "subtitled", "hardsub", "softsub", "farsi_sub", "persian_sub", "subtitled_links", "sub_links",
            "subtitled_streams", "sub_streams", "subtitled_downloads", "subtitled_files", "subtitled_qualities"
        )
        for (key in listKeys) {
            val node = obj.opt(key) ?: continue
            val keyIsDub = detectDub(key)
            val keyIsSub = detectSub(key)
            val keyDub = if (keyIsDub) true else inheritedDubbed
            val keySub = if (keyIsSub) true else inheritedSubbed
            val keyHint = listOfNotNull(inheritedHint, key.takeIf { keyIsDub || keyIsSub }).joinToString(" ").ifBlank { null }
            parseStreamNode(
                node = node,
                defaultLabel = "",
                parentHint = keyHint,
                parentDubbed = keyDub,
                parentSubbed = keySub,
                depth = 0
            )
        }

        return result
    }

    private fun looksLikeStreamUrl(url: String): Boolean {
        val lower = url.lowercase().substringBefore('?')
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg") || lower.endsWith(".png") ||
            lower.endsWith(".webp") || lower.endsWith(".gif") || lower.endsWith(".svg") ||
            lower.endsWith(".srt") || lower.endsWith(".vtt") || lower.endsWith(".ass") ||
            lower.endsWith(".ssa") || lower.endsWith(".ttml")
        ) {
            return false
        }
        return lower.startsWith("http://") || lower.startsWith("https://")
    }

    private fun extractSubtitles(obj: JSONObject): List<SubtitleTrack> {
        val out = mutableListOf<SubtitleTrack>()
        val seen = mutableSetOf<String>()

        fun addSub(label: String, lang: String?, rawUrl: String?) {
            val resolved = resolveUrl(rawUrl) ?: return
            if (seen.add(resolved)) {
                out.add(SubtitleTrack(label = label, language = lang, url = resolved))
            }
        }

        fun collectFrom(sourceObj: JSONObject) {
            sourceObj.firstString(
                "subtitle_url", "subtitle", "vtt_url", "srt_url",
                "farsi_sub_url", "persian_subtitle", "srt", "vtt"
            )?.let {
                addSub("فارسی", "fa", it)
            }

            val arr = sourceObj.firstArray(
                "subtitles", "captions", "subs", "tracks", "text_tracks", "subtitle_links"
            )
            if (arr != null) {
                for (i in 0 until arr.length()) {
                    when (val entry = arr.opt(i)) {
                        is String -> addSub("زیرنویس فارسی ${if (i == 0) "" else (i + 1).toString()}".trim(), "fa", entry)
                        is JSONObject -> {
                            val url = entry.firstString("url", "src", "file", "link", "path", "subtitle_url")
                            val lang = entry.firstString("lang", "language", "code", "srclang")
                            val label = entry.firstString("label", "title", "name")
                                ?: when (lang?.lowercase()) {
                                    "fa", "per", "fas" -> "فارسی"
                                    "en", "eng" -> "انگلیسی"
                                    else -> lang ?: "زیرنویس ${i + 1}"
                                }
                            addSub(label, lang, url)
                        }
                    }
                }
            }
        }

        collectFrom(obj)

        // Also check subtitle URLs nested inside stream/download entries or boxes
        val containerKeys = listOf("streams", "links", "downloads", "download_links", "download_boxes", "boxes", "subtitled", "subtitled_links")
        for (ck in containerKeys) {
            when (val node = obj.opt(ck)) {
                is JSONArray -> {
                    for (i in 0 until node.length()) {
                        node.optJSONObject(i)?.let { collectFrom(it) }
                    }
                }
                is JSONObject -> collectFrom(node)
            }
        }
        return out
    }

    private fun extractSeasons(obj: JSONObject): List<SeasonItem> {
        val collected = mutableListOf<SeasonItem>()

        obj.firstArray("seasons", "season_list")?.let {
            collected.addAll(parseSeasonArray(it))
        }
        obj.firstArray("dubbed_seasons", "dub_seasons")?.let {
            collected.addAll(parseSeasonArray(it, forcedDubbed = true, forcedSubbed = false, forcedHint = "دوبله فارسی"))
        }
        obj.firstArray("subtitled_seasons", "sub_seasons")?.let {
            collected.addAll(parseSeasonArray(it, forcedDubbed = false, forcedSubbed = true, forcedHint = "زیرنویس فارسی"))
        }

        if (collected.isNotEmpty()) {
            return mergeSeasonsByNumber(collected)
        }

        val flatEpisodes = mutableListOf<EpisodeItem>()
        obj.firstArray("episodes", "episode_list")?.let {
            flatEpisodes.addAll(parseEpisodeArray(it, defaultSeason = 1))
        }
        obj.firstArray("dubbed_episodes", "dub_episodes")?.let {
            flatEpisodes.addAll(parseEpisodeArray(it, defaultSeason = 1, inheritedDubbed = true, inheritedSubbed = false, inheritedHint = "دوبله فارسی"))
        }
        obj.firstArray("subtitled_episodes", "sub_episodes")?.let {
            flatEpisodes.addAll(parseEpisodeArray(it, defaultSeason = 1, inheritedDubbed = false, inheritedSubbed = true, inheritedHint = "زیرنویس فارسی"))
        }

        if (flatEpisodes.isNotEmpty()) {
            return flatEpisodes.groupBy { it.seasonNumber }.toSortedMap().map { (seasonNum, eps) ->
                SeasonItem(
                    id = "season_$seasonNum",
                    seasonNumber = seasonNum,
                    title = "فصل $seasonNum",
                    episodes = mergeEpisodesByNumber(eps)
                )
            }
        }
        return emptyList()
    }

    private fun mergeSeasonsByNumber(seasons: List<SeasonItem>): List<SeasonItem> {
        return seasons.groupBy { it.seasonNumber }.toSortedMap().map { (seasonNum, group) ->
            val primary = group.first()
            val mergedEpisodes = mergeEpisodesByNumber(group.flatMap { it.episodes })
            SeasonItem(
                id = primary.id,
                seasonNumber = seasonNum,
                title = primary.title.ifBlank { "فصل $seasonNum" },
                episodes = mergedEpisodes
            )
        }
    }

    private fun mergeEpisodesByNumber(episodes: List<EpisodeItem>): List<EpisodeItem> {
        return episodes.groupBy { it.episodeNumber }.toSortedMap().map { (_, group) ->
            val primary = group.first()
            val combinedStreams = group.flatMap { it.streams }.distinctBy { it.url }
            val combinedSubs = group.flatMap { it.subtitles }.distinctBy { it.url }
            primary.copy(
                duration = group.firstNotNullOfOrNull { it.duration },
                thumbnailUrl = group.firstNotNullOfOrNull { it.thumbnailUrl },
                overview = group.firstNotNullOfOrNull { it.overview },
                streams = combinedStreams,
                subtitles = combinedSubs
            )
        }
    }

    private fun parseSeasonArray(
        array: JSONArray,
        forcedDubbed: Boolean? = null,
        forcedSubbed: Boolean? = null,
        forcedHint: String? = null
    ): List<SeasonItem> {
        val result = mutableListOf<SeasonItem>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            val number = obj.firstInt("season_number", "number", "season", "order") ?: (i + 1)
            val rawTitle = obj.firstString("title_fa", "title", "name")
            val seasonHint = listOfNotNull(
                forcedHint,
                rawTitle,
                obj.firstString("audio_type", "language", "type", "version", "version_type")
            ).joinToString(" ").takeIf { it.isNotBlank() }

            val seasonDub = forcedDubbed ?: obj.firstBoolean("is_dubbed", "dubbed", "has_dub")
            val seasonSub = forcedSubbed ?: obj.firstBoolean("is_subtitled", "subtitled", "has_sub", "has_subtitle")

            val seasonEpisodes = mutableListOf<EpisodeItem>()
            obj.firstArray("episodes", "episode_list", "items", "videos")?.let {
                seasonEpisodes.addAll(
                    parseEpisodeArray(
                        array = it,
                        defaultSeason = number,
                        inheritedDubbed = seasonDub,
                        inheritedSubbed = seasonSub,
                        inheritedHint = seasonHint
                    )
                )
            }
            obj.firstArray("dubbed_episodes", "dub_episodes")?.let {
                seasonEpisodes.addAll(
                    parseEpisodeArray(
                        array = it,
                        defaultSeason = number,
                        inheritedDubbed = true,
                        inheritedSubbed = false,
                        inheritedHint = "دوبله فارسی"
                    )
                )
            }
            obj.firstArray("subtitled_episodes", "sub_episodes")?.let {
                seasonEpisodes.addAll(
                    parseEpisodeArray(
                        array = it,
                        defaultSeason = number,
                        inheritedDubbed = false,
                        inheritedSubbed = true,
                        inheritedHint = "زیرنویس فارسی"
                    )
                )
            }

            val mergedEps = mergeEpisodesByNumber(seasonEpisodes)
            if (mergedEps.isEmpty() && obj.firstString("season_number", "number", "title", "name") == null) {
                continue
            }
            val title = rawTitle ?: "فصل $number"
            val id = obj.firstString("id", "_id") ?: "season_$number"
            result.add(
                SeasonItem(
                    id = id,
                    seasonNumber = number,
                    title = title,
                    episodes = mergedEps
                )
            )
        }
        return result.sortedBy { it.seasonNumber }
    }

    private fun parseEpisodeArray(
        array: JSONArray,
        defaultSeason: Int,
        inheritedDubbed: Boolean? = null,
        inheritedSubbed: Boolean? = null,
        inheritedHint: String? = null
    ): List<EpisodeItem> {
        val result = mutableListOf<EpisodeItem>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            val seasonNum = obj.firstInt("season_number", "season") ?: defaultSeason
            val epNum = obj.firstInt("episode_number", "number", "episode", "order") ?: (i + 1)
            val title = obj.firstString("title_fa", "title", "name") ?: "قسمت $epNum"
            val id = obj.firstString("id", "_id") ?: "s${seasonNum}_e$epNum"
            val duration = obj.firstString("duration", "runtime", "length")
            val thumb = resolveUrl(
                obj.firstString("thumbnail", "thumb", "image", "still", "still_path", "poster", "cover")
            )
            val overview = obj.firstString("overview", "summary", "description", "plot")
            val epDub = obj.firstBoolean("is_dubbed", "dubbed", "has_dub") ?: inheritedDubbed
            val epSub = obj.firstBoolean("is_subtitled", "subtitled", "has_sub", "has_subtitle") ?: inheritedSubbed
            val epHint = listOfNotNull(
                inheritedHint,
                obj.firstString("audio_type", "language", "type", "version", "version_type")
            ).joinToString(" ").takeIf { it.isNotBlank() }

            val streams = extractStreams(
                obj = obj,
                inheritedDubbed = epDub,
                inheritedSubbed = epSub,
                inheritedHint = epHint
            )
            val subtitles = extractSubtitles(obj)

            result.add(
                EpisodeItem(
                    id = id,
                    seasonNumber = seasonNum,
                    episodeNumber = epNum,
                    title = title,
                    duration = duration,
                    thumbnailUrl = thumb,
                    overview = overview,
                    streams = streams,
                    subtitles = subtitles
                )
            )
        }
        return result.sortedBy { it.episodeNumber }
    }

    private fun parseRootObject(raw: String): JSONObject? {
        val trimmed = raw.trim()
        if (!trimmed.startsWith("{")) return null
        return try {
            JSONObject(trimmed)
        } catch (_: Exception) {
            null
        }
    }

    private fun parseRootArray(raw: String): JSONArray? {
        val trimmed = raw.trim()
        if (!trimmed.startsWith("[")) return null
        return try {
            JSONArray(trimmed)
        } catch (_: Exception) {
            null
        }
    }

    private fun unwrapPrimaryObject(root: JSONObject, candidateKeys: List<String>): JSONObject {
        var current = root
        repeat(2) {
            var stepped = false
            for (key in candidateKeys) {
                val child = current.optJSONObject(key)
                if (child != null) {
                    current = child
                    stepped = true
                    break
                }
            }
            if (!stepped) return current
        }
        return current
    }

    private fun extractArray(raw: String, candidateKeys: List<String>): JSONArray? {
        parseRootArray(raw)?.let { return it }
        val root = parseRootObject(raw) ?: return null
        for (key in candidateKeys) {
            root.optJSONArray(key)?.let { return it }
        }
        val nested = root.optJSONObject("data") ?: root.optJSONObject("result")
        if (nested != null) {
            for (key in candidateKeys) {
                nested.optJSONArray(key)?.let { return it }
            }
        }
        return null
    }

    private fun findFirstTitleLikeArray(obj: JSONObject): JSONArray? {
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val arr = obj.optJSONArray(k)
            if (arr != null && arr.length() > 0 && arr.optJSONObject(0) != null) {
                return arr
            }
        }
        return null
    }

    private fun humanizeRowKey(key: String): String {
        return when (key.lowercase()) {
            "latest", "latest_titles", "newest", "new_releases" -> "تازه‌ترین‌ها"
            "latest_movies", "new_movies", "movies" -> "جدیدترین فیلم‌ها"
            "latest_series", "new_series", "series" -> "جدیدترین سریال‌ها"
            "trending", "hot" -> "پرطرفدارها"
            "popular", "popular_movies", "top" -> "محبوب‌ترین‌ها"
            "top_rated", "imdb_top" -> "برترین امتیازها"
            "recommended", "picks" -> "پیشنهاد فیلم‌کیس"
            "iranian", "persian" -> "ایرانی"
            "animation", "animations" -> "انیمیشن‌ها"
            else -> key.replace('_', ' ').replace('-', ' ').trim()
        }
    }

    private fun inferTypeFromKey(key: String): String? {
        val lower = key.lowercase()
        return when {
            lower.contains("series") || lower.contains("serial") || lower.contains("tv") -> "series"
            lower.contains("movie") || lower.contains("film") -> "movie"
            else -> null
        }
    }

    private fun JSONObject.firstString(vararg keys: String): String? {
        for (key in keys) {
            if (!has(key) || isNull(key)) continue
            val value = opt(key)
            when (value) {
                is String -> {
                    val trimmed = value.trim()
                    if (trimmed.isNotEmpty() && !trimmed.equals("null", ignoreCase = true)) {
                        return trimmed
                    }
                }
                is Number -> return value.toString()
            }
        }
        return null
    }

    private fun JSONObject.firstInt(vararg keys: String): Int? {
        for (key in keys) {
            if (!has(key) || isNull(key)) continue
            val value = opt(key)
            when (value) {
                is Number -> return value.toInt()
                is String -> value.trim().toIntOrNull()?.let { return it }
            }
        }
        return null
    }

    private fun JSONObject.firstBoolean(vararg keys: String): Boolean? {
        for (key in keys) {
            if (!has(key) || isNull(key)) continue
            val value = opt(key)
            when (value) {
                is Boolean -> return value
                is Number -> return value.toInt() != 0
                is String -> when (value.trim().lowercase()) {
                    "true", "1", "yes" -> return true
                    "false", "0", "no" -> return false
                }
            }
        }
        return null
    }

    private fun JSONObject.firstArray(vararg keys: String): JSONArray? {
        for (key in keys) {
            val arr = optJSONArray(key)
            if (arr != null) return arr
        }
        return null
    }
}
