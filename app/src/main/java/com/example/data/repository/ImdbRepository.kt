package com.example.data.repository

import com.example.core.ApiConstants
import com.example.data.cache.SimpleDiskCache
import com.example.data.model.ImdbBoxOfficeItem
import com.example.data.model.ImdbCalendarGroup
import com.example.data.model.ImdbCalendarMovie
import com.example.data.model.ImdbNewsItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONArray
import org.json.JSONObject
import java.text.NumberFormat
import java.util.Locale
import java.util.concurrent.TimeUnit

class ImdbRepository(
    private val cache: SimpleDiskCache
) {
    private val client = OkHttpClient.Builder()
        .connectTimeout(15L, TimeUnit.SECONDS)
        .readTimeout(20L, TimeUnit.SECONDS)
        .followRedirects(true)
        .followSslRedirects(true)
        .build()

    suspend fun fetchBoxOffice(forceRefresh: Boolean = false): Result<List<ImdbBoxOfficeItem>> =
        withContext(Dispatchers.IO) {
            if (!forceRefresh) {
                cache.getFresh(KEY_BOX_OFFICE, ApiConstants.IMDB_CACHE_TTL_MS)?.let { cached ->
                    val parsed = decodeBoxOfficeCache(cached)
                    if (parsed.isNotEmpty()) return@withContext Result.success(parsed)
                }
            }

            val html = fetchHtmlWithFallback(
                listOf(
                    ApiConstants.IMDB_BOX_OFFICE_URL,
                    "https://m.imdb.com/chart/boxoffice/"
                )
            )
            val parsed = if (html != null) parseBoxOfficeHtml(html) else emptyList()
            if (parsed.isNotEmpty()) {
                cache.put(KEY_BOX_OFFICE, encodeBoxOfficeCache(parsed))
                return@withContext Result.success(parsed)
            }

            cache.getStale(KEY_BOX_OFFICE)?.let { stale ->
                val fallback = decodeBoxOfficeCache(stale)
                if (fallback.isNotEmpty()) return@withContext Result.success(fallback)
            }

            Result.failure(IllegalStateException("امکان دریافت جدول باکس آفیس از IMDb فراهم نشد"))
        }

    suspend fun fetchCalendar(forceRefresh: Boolean = false): Result<List<ImdbCalendarGroup>> =
        withContext(Dispatchers.IO) {
            if (!forceRefresh) {
                cache.getFresh(KEY_CALENDAR, ApiConstants.IMDB_CACHE_TTL_MS)?.let { cached ->
                    val parsed = decodeCalendarCache(cached)
                    if (parsed.isNotEmpty()) return@withContext Result.success(parsed)
                }
            }

            val html = fetchHtmlWithFallback(
                listOf(
                    ApiConstants.IMDB_CALENDAR_URL,
                    "https://www.imdb.com/calendar/?ref_=rlm&region=US&type=MOVIE",
                    "https://m.imdb.com/calendar/"
                )
            )
            val parsed = if (html != null) parseCalendarHtml(html) else emptyList()
            if (parsed.isNotEmpty()) {
                cache.put(KEY_CALENDAR, encodeCalendarCache(parsed))
                return@withContext Result.success(parsed)
            }

            cache.getStale(KEY_CALENDAR)?.let { stale ->
                val fallback = decodeCalendarCache(stale)
                if (fallback.isNotEmpty()) return@withContext Result.success(fallback)
            }

            Result.failure(IllegalStateException("امکان دریافت تقویم اکران از IMDb فراهم نشد"))
        }

    suspend fun fetchMovieNews(forceRefresh: Boolean = false): Result<List<ImdbNewsItem>> =
        withContext(Dispatchers.IO) {
            if (!forceRefresh) {
                cache.getFresh(KEY_NEWS, ApiConstants.IMDB_CACHE_TTL_MS)?.let { cached ->
                    val parsed = decodeNewsCache(cached)
                    if (parsed.isNotEmpty()) return@withContext Result.success(parsed)
                }
            }

            val html = fetchHtmlWithFallback(
                listOf(
                    ApiConstants.IMDB_MOVIE_NEWS_URL,
                    "https://m.imdb.com/news/movie/"
                )
            )
            val parsed = if (html != null) parseNewsHtml(html) else emptyList()
            if (parsed.isNotEmpty()) {
                cache.put(KEY_NEWS, encodeNewsCache(parsed))
                return@withContext Result.success(parsed)
            }

            cache.getStale(KEY_NEWS)?.let { stale ->
                val fallback = decodeNewsCache(stale)
                if (fallback.isNotEmpty()) return@withContext Result.success(fallback)
            }

            Result.failure(IllegalStateException("امکان دریافت اخبار سینما از IMDb فراهم نشد"))
        }

    private fun fetchHtmlWithFallback(urls: List<String>): String? {
        for (url in urls) {
            for (ua in USER_AGENTS) {
                val html = runCatching {
                    val request = Request.Builder()
                        .url(url)
                        .header("User-Agent", ua)
                        .header("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8")
                        .header("Accept-Language", "en-US,en;q=0.9")
                        .header("Referer", "https://www.imdb.com/")
                        .header("Upgrade-Insecure-Requests", "1")
                        .build()
                    client.newCall(request).execute().use { resp ->
                        if (!resp.isSuccessful) return@use null
                        val body = resp.body?.string().orEmpty()
                        if (body.length > 500 && !body.contains("awsWafCaptcha", ignoreCase = true)) {
                            body
                        } else {
                            null
                        }
                    }
                }.getOrNull()
                if (html != null) return html
            }
        }
        return null
    }

    // =========================================================================
    // 1. BOX OFFICE PARSING
    // =========================================================================

    private fun parseBoxOfficeHtml(html: String): List<ImdbBoxOfficeItem> {
        // Strategy A: __NEXT_DATA__
        extractNextDataJson(html)?.let { nextData ->
            val items = parseBoxOfficeFromNextData(nextData)
            if (items.isNotEmpty()) return items
        }

        // Strategy B: JSON-LD ItemList
        extractJsonLdBlocks(html).forEach { ld ->
            val items = parseBoxOfficeFromJsonLd(ld)
            if (items.isNotEmpty()) return items
        }

        return emptyList()
    }

    private fun parseBoxOfficeFromNextData(root: JSONObject): List<ImdbBoxOfficeItem> {
        val pageProps = root.optJSONObject("props")?.optJSONObject("pageProps") ?: root
        val pageData = pageProps.optJSONObject("pageData") ?: pageProps

        val edges = pageData.optJSONObject("topBoxOfficeTitleList")?.optJSONArray("edges")
            ?: pageData.optJSONObject("chartTitles")?.optJSONArray("edges")
            ?: findJsonArrayByPredicate(pageProps) { arr ->
                if (arr.length() == 0) return@findJsonArrayByPredicate false
                val first = arr.optJSONObject(0) ?: return@findJsonArrayByPredicate false
                val node = first.optJSONObject("node") ?: first
                node.has("weekendGross") || node.has("lifetimeGross") ||
                    (first.has("weekendGross") && first.has("title"))
            }
            ?: return emptyList()

        val result = mutableListOf<ImdbBoxOfficeItem>()
        for (i in 0 until edges.length()) {
            val raw = edges.optJSONObject(i) ?: continue
            val node = raw.optJSONObject("node") ?: raw
            val titleObj = node.optJSONObject("title") ?: node

            val imdbId = titleObj.optString("id").ifBlank { node.optString("id") }
            val titleText = extractTitleText(titleObj).ifBlank { extractTitleText(node) }
            if (titleText.isBlank()) continue

            val posterUrl = optimizeImdbImage(
                titleObj.optJSONObject("primaryImage")?.optString("url")
                    ?: node.optJSONObject("primaryImage")?.optString("url")
            )
            val ratingDouble = titleObj.optJSONObject("ratingsSummary")?.optDouble("aggregateRating", -1.0)
                ?: node.optJSONObject("ratingsSummary")?.optDouble("aggregateRating", -1.0)
                ?: -1.0
            val rating = if (ratingDouble > 0.0) String.format(Locale.US, "%.1f", ratingDouble) else null

            val weekendObj = node.optJSONObject("weekendGross")
                ?: raw.optJSONObject("weekendGross")
                ?: titleObj.optJSONObject("weekendGross")
            val lifetimeObj = node.optJSONObject("lifetimeGross")
                ?: raw.optJSONObject("lifetimeGross")
                ?: titleObj.optJSONObject("lifetimeGross")
                ?: node.optJSONObject("totalGross")

            val weekendGross = formatMoneyObject(weekendObj)
            val totalGross = formatMoneyObject(lifetimeObj)

            val weeks = node.optInt("weeksReleased", -1).takeIf { it > 0 }
                ?: raw.optInt("weeksReleased", -1).takeIf { it > 0 }
                ?: node.optJSONObject("release")?.optInt("weeks", -1)?.takeIf { it > 0 }
                ?: node.optJSONObject("boxOffice")?.optInt("weeksReleased", -1)?.takeIf { it > 0 }

            val rank = raw.optInt("currentRank", i + 1).takeIf { it > 0 } ?: (i + 1)
            val url = if (imdbId.startsWith("tt")) "https://www.imdb.com/title/$imdbId/" else ApiConstants.IMDB_BOX_OFFICE_URL

            result.add(
                ImdbBoxOfficeItem(
                    rank = rank,
                    imdbId = imdbId.ifBlank { "bo_$rank" },
                    title = cleanHtmlText(titleText),
                    posterUrl = posterUrl,
                    rating = rating,
                    weekendGross = weekendGross,
                    totalGross = totalGross,
                    weeksReleased = weeks,
                    imdbUrl = url
                )
            )
        }
        return result.sortedBy { it.rank }.take(15)
    }

    private fun parseBoxOfficeFromJsonLd(ld: JSONObject): List<ImdbBoxOfficeItem> {
        val list = ld.optJSONArray("itemListElement") ?: return emptyList()
        val result = mutableListOf<ImdbBoxOfficeItem>()
        for (i in 0 until list.length()) {
            val entry = list.optJSONObject(i) ?: continue
            val item = entry.optJSONObject("item") ?: entry
            val name = cleanHtmlText(item.optString("name"))
            if (name.isBlank()) continue
            val url = item.optString("url").ifBlank { ApiConstants.IMDB_BOX_OFFICE_URL }
            val fullUrl = if (url.startsWith("http")) url else "https://www.imdb.com$url"
            val idMatch = Regex("tt\\d+").find(fullUrl)?.value ?: "bo_${i + 1}"
            val image = optimizeImdbImage(item.optString("image").takeIf { it.isNotBlank() })
            val ratingVal = item.optJSONObject("aggregateRating")?.optDouble("ratingValue", -1.0) ?: -1.0
            val rating = if (ratingVal > 0.0) String.format(Locale.US, "%.1f", ratingVal) else null
            result.add(
                ImdbBoxOfficeItem(
                    rank = i + 1,
                    imdbId = idMatch,
                    title = name,
                    posterUrl = image,
                    rating = rating,
                    imdbUrl = fullUrl
                )
            )
        }
        return result.take(15)
    }

    // =========================================================================
    // 2. RELEASE CALENDAR PARSING
    // =========================================================================

    private fun parseCalendarHtml(html: String): List<ImdbCalendarGroup> {
        extractNextDataJson(html)?.let { nextData ->
            val groups = parseCalendarFromNextData(nextData)
            if (groups.isNotEmpty()) return groups
        }
        return emptyList()
    }

    private fun parseCalendarFromNextData(root: JSONObject): List<ImdbCalendarGroup> {
        val pageProps = root.optJSONObject("props")?.optJSONObject("pageProps") ?: root
        val groupsArray = pageProps.optJSONArray("groups")
            ?: pageProps.optJSONObject("pageData")?.optJSONArray("groups")
            ?: findJsonArrayByPredicate(pageProps) { arr ->
                if (arr.length() == 0) return@findJsonArrayByPredicate false
                val first = arr.optJSONObject(0) ?: return@findJsonArrayByPredicate false
                first.has("group") && first.has("entries")
            }
            ?: return emptyList()

        val result = mutableListOf<ImdbCalendarGroup>()
        for (i in 0 until groupsArray.length()) {
            val grp = groupsArray.optJSONObject(i) ?: continue
            val dateLabel = cleanHtmlText(grp.optString("group")).ifBlank { continue }
            val entries = grp.optJSONArray("entries") ?: continue
            val movies = mutableListOf<ImdbCalendarMovie>()

            for (j in 0 until entries.length()) {
                val entry = entries.optJSONObject(j) ?: continue
                val title = extractTitleText(entry)
                if (title.isBlank()) continue
                val id = entry.optString("id").ifBlank { "cal_${i}_$j" }
                val poster = optimizeImdbImage(
                    entry.optJSONObject("imgModel")?.optString("url")
                        ?: entry.optJSONObject("primaryImage")?.optString("url")
                        ?: entry.optString("image").takeIf { it.isNotBlank() }
                )
                val genres = extractStringList(entry.optJSONArray("genres"))
                val cast = extractStringList(entry.optJSONArray("starring"))
                    .ifEmpty { extractStringList(entry.optJSONArray("cast")) }
                val url = if (id.startsWith("tt")) "https://www.imdb.com/title/$id/" else ApiConstants.IMDB_CALENDAR_URL

                movies.add(
                    ImdbCalendarMovie(
                        imdbId = id,
                        title = cleanHtmlText(title),
                        releaseDate = dateLabel,
                        posterUrl = poster,
                        genres = genres.take(3),
                        cast = cast.take(3),
                        imdbUrl = url
                    )
                )
            }
            if (movies.isNotEmpty()) {
                result.add(ImdbCalendarGroup(dateLabel = dateLabel, movies = movies))
            }
        }
        return result.take(25)
    }

    // =========================================================================
    // 3. MOVIE NEWS PARSING
    // =========================================================================

    private fun parseNewsHtml(html: String): List<ImdbNewsItem> {
        extractNextDataJson(html)?.let { nextData ->
            val items = parseNewsFromNextData(nextData)
            if (items.isNotEmpty()) return items
        }
        extractJsonLdBlocks(html).forEach { ld ->
            val items = parseNewsFromJsonLd(ld)
            if (items.isNotEmpty()) return items
        }
        return emptyList()
    }

    private fun parseNewsFromNextData(root: JSONObject): List<ImdbNewsItem> {
        val pageProps = root.optJSONObject("props")?.optJSONObject("pageProps") ?: root
        val edges = pageProps.optJSONObject("news")?.optJSONArray("edges")
            ?: pageProps.optJSONObject("pageData")?.optJSONObject("news")?.optJSONArray("edges")
            ?: findJsonArrayByPredicate(pageProps) { arr ->
                if (arr.length() == 0) return@findJsonArrayByPredicate false
                val first = arr.optJSONObject(0) ?: return@findJsonArrayByPredicate false
                val node = first.optJSONObject("node") ?: first
                node.has("articleTitle") || (node.has("headline") && node.has("date"))
            }
            ?: return emptyList()

        val result = mutableListOf<ImdbNewsItem>()
        for (i in 0 until edges.length()) {
            val raw = edges.optJSONObject(i) ?: continue
            val node = raw.optJSONObject("node") ?: raw

            val headline = cleanHtmlText(
                node.optJSONObject("articleTitle")?.optString("plainText")
                    ?: node.optString("articleTitle").takeIf { !it.startsWith("{") }
                    ?: node.optString("headline")
            )
            if (headline.isBlank()) continue

            val id = node.optString("id").ifBlank { "news_$i" }
            val summary = cleanHtmlText(
                node.optJSONObject("text")?.optString("plainText")
                    ?: node.optJSONObject("text")?.optString("plaidHtml")
                    ?: node.optString("description")
            ).takeIf { it.isNotBlank() }

            val imageUrl = optimizeImdbImage(
                node.optJSONObject("image")?.optString("url")
                    ?: node.optJSONObject("primaryImage")?.optString("url")
            )
            val source = cleanHtmlText(
                node.optJSONObject("source")?.optJSONObject("homepage")?.optString("label")
                    ?: node.optJSONObject("source")?.optString("label")
                    ?: ""
            ).takeIf { it.isNotBlank() }

            val byline = cleanHtmlText(node.optString("byline")).takeIf { it.isNotBlank() }
            val date = formatIsoDate(node.optString("date"))
            val externalUrl = node.optString("externalUrl").takeIf { it.startsWith("http") }
                ?: if (id.startsWith("ni")) "https://www.imdb.com/news/$id/" else ApiConstants.IMDB_MOVIE_NEWS_URL

            result.add(
                ImdbNewsItem(
                    id = id,
                    headline = headline,
                    summary = summary,
                    imageUrl = imageUrl,
                    source = source,
                    byline = byline,
                    publishedDate = date,
                    articleUrl = externalUrl
                )
            )
        }
        return result.take(30)
    }

    private fun parseNewsFromJsonLd(ld: JSONObject): List<ImdbNewsItem> {
        val list = ld.optJSONArray("itemListElement") ?: return emptyList()
        val result = mutableListOf<ImdbNewsItem>()
        for (i in 0 until list.length()) {
            val entry = list.optJSONObject(i) ?: continue
            val item = entry.optJSONObject("item") ?: entry
            val headline = cleanHtmlText(item.optString("headline").ifBlank { item.optString("name") })
            if (headline.isBlank()) continue
            val url = item.optString("url").takeIf { it.startsWith("http") } ?: ApiConstants.IMDB_MOVIE_NEWS_URL
            val image = optimizeImdbImage(item.optString("image").takeIf { it.isNotBlank() })
            result.add(
                ImdbNewsItem(
                    id = "ld_news_$i",
                    headline = headline,
                    summary = cleanHtmlText(item.optString("description")).takeIf { it.isNotBlank() },
                    imageUrl = image,
                    publishedDate = formatIsoDate(item.optString("datePublished")),
                    articleUrl = url
                )
            )
        }
        return result.take(25)
    }

    // =========================================================================
    // SHARED HTML / JSON EXTRACTION UTILITIES
    // =========================================================================

    private fun extractNextDataJson(html: String): JSONObject? {
        val marker = "id=\"__NEXT_DATA__\""
        val markerIdx = html.indexOf(marker)
        if (markerIdx < 0) return null
        val jsonStart = html.indexOf('>', markerIdx)
        if (jsonStart < 0) return null
        val jsonEnd = html.indexOf("</script>", jsonStart)
        if (jsonEnd < 0) return null
        val raw = html.substring(jsonStart + 1, jsonEnd).trim()
        return runCatching { JSONObject(raw) }.getOrNull()
    }

    private fun extractJsonLdBlocks(html: String): List<JSONObject> {
        val blocks = mutableListOf<JSONObject>()
        val marker = "application/ld+json"
        var searchFrom = 0
        while (true) {
            val idx = html.indexOf(marker, searchFrom)
            if (idx < 0) break
            val start = html.indexOf('>', idx)
            if (start < 0) break
            val end = html.indexOf("</script>", start)
            if (end < 0) break
            val raw = html.substring(start + 1, end).trim()
            runCatching { JSONObject(raw) }.getOrNull()?.let { blocks.add(it) }
            searchFrom = end + 9
        }
        return blocks
    }

    private fun findJsonArrayByPredicate(
        node: Any?,
        depth: Int = 0,
        predicate: (JSONArray) -> Boolean
    ): JSONArray? {
        if (node == null || depth > 8) return null
        when (node) {
            is JSONArray -> {
                if (predicate(node)) return node
                for (i in 0 until minOf(node.length(), 15)) {
                    findJsonArrayByPredicate(node.opt(i), depth + 1, predicate)?.let { return it }
                }
            }
            is JSONObject -> {
                val keys = node.keys()
                while (keys.hasNext()) {
                    val key = keys.next()
                    findJsonArrayByPredicate(node.opt(key), depth + 1, predicate)?.let { return it }
                }
            }
        }
        return null
    }

    private fun extractTitleText(obj: JSONObject): String {
        val nested = obj.optJSONObject("titleText")?.optString("text")
        if (!nested.isNullOrBlank()) return nested
        val direct = obj.optString("titleText")
        if (direct.isNotBlank() && !direct.startsWith("{")) return direct
        val original = obj.optJSONObject("originalTitleText")?.optString("text")
        if (!original.isNullOrBlank()) return original
        return obj.optString("title").ifBlank { obj.optString("name") }
    }

    private fun extractStringList(arr: JSONArray?): List<String> {
        if (arr == null) return emptyList()
        return buildList {
            for (i in 0 until arr.length()) {
                val elem = arr.opt(i)
                when (elem) {
                    is String -> cleanHtmlText(elem).takeIf { it.isNotBlank() }?.let { add(it) }
                    is JSONObject -> {
                        val txt = elem.optString("text")
                            .ifBlank { elem.optString("name") }
                            .ifBlank { elem.optJSONObject("nameText")?.optString("text").orEmpty() }
                        cleanHtmlText(txt).takeIf { it.isNotBlank() }?.let { add(it) }
                    }
                }
            }
        }
    }

    private fun formatMoneyObject(obj: JSONObject?): String? {
        if (obj == null) return null
        val total = obj.optJSONObject("total") ?: obj
        val amount = total.optLong("amount", -1L)
        if (amount <= 0L) return null
        val currency = total.optString("currency", "USD")
        val symbol = if (currency.equals("USD", ignoreCase = true)) "$" else "$currency "
        return when {
            amount >= 1_000_000_000L -> String.format(Locale.US, "%s%.2fB", symbol, amount / 1_000_000_000.0)
            amount >= 1_000_000L -> String.format(Locale.US, "%s%.1fM", symbol, amount / 1_000_000.0)
            amount >= 1_000L -> String.format(Locale.US, "%s%.0fK", symbol, amount / 1_000.0)
            else -> "$symbol${NumberFormat.getInstance(Locale.US).format(amount)}"
        }
    }

    private fun formatIsoDate(raw: String?): String? {
        val clean = raw?.trim().orEmpty()
        if (clean.isBlank()) return null
        return clean.substringBefore('T').take(16)
    }

    private fun optimizeImdbImage(rawUrl: String?): String? {
        val url = rawUrl?.trim().orEmpty()
        if (url.isBlank() || !url.startsWith("http")) return null
        return if (url.contains("._V1_.") && !url.contains("UX")) {
            url.replace("._V1_.", "._V1_QL75_UX420_.")
        } else {
            url
        }
    }

    private fun cleanHtmlText(raw: String?): String {
        if (raw.isNullOrBlank()) return ""
        return raw
            .replace(Regex("<[^>]*>"), " ")
            .replace("&amp;", "&")
            .replace("&quot;", "\"")
            .replace("&#39;", "'")
            .replace("&#x27;", "'")
            .replace("&apos;", "'")
            .replace("&nbsp;", " ")
            .replace("&ndash;", "–")
            .replace("&mdash;", "—")
            .replace("&lsquo;", "‘")
            .replace("&rsquo;", "’")
            .replace("&ldquo;", "“")
            .replace("&rdquo;", "”")
            .replace(Regex("\\s+"), " ")
            .trim()
    }

    // =========================================================================
    // CACHE SERIALIZATION
    // =========================================================================

    private fun encodeBoxOfficeCache(list: List<ImdbBoxOfficeItem>): String {
        val arr = JSONArray()
        list.forEach { item ->
            arr.put(
                JSONObject().apply {
                    put("rank", item.rank)
                    put("id", item.imdbId)
                    put("title", item.title)
                    put("poster", item.posterUrl.orEmpty())
                    put("rating", item.rating.orEmpty())
                    put("weekend", item.weekendGross.orEmpty())
                    put("total", item.totalGross.orEmpty())
                    put("weeks", item.weeksReleased ?: -1)
                    put("url", item.imdbUrl)
                }
            )
        }
        return arr.toString()
    }

    private fun decodeBoxOfficeCache(raw: String): List<ImdbBoxOfficeItem> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    ImdbBoxOfficeItem(
                        rank = o.optInt("rank", i + 1),
                        imdbId = o.optString("id"),
                        title = o.optString("title"),
                        posterUrl = o.optString("poster").takeIf { it.isNotBlank() },
                        rating = o.optString("rating").takeIf { it.isNotBlank() },
                        weekendGross = o.optString("weekend").takeIf { it.isNotBlank() },
                        totalGross = o.optString("total").takeIf { it.isNotBlank() },
                        weeksReleased = o.optInt("weeks", -1).takeIf { it > 0 },
                        imdbUrl = o.optString("url", ApiConstants.IMDB_BOX_OFFICE_URL)
                    )
                )
            }
        }
    }.getOrDefault(emptyList())

    private fun encodeCalendarCache(groups: List<ImdbCalendarGroup>): String {
        val arr = JSONArray()
        groups.forEach { grp ->
            val mArr = JSONArray()
            grp.movies.forEach { m ->
                mArr.put(
                    JSONObject().apply {
                        put("id", m.imdbId)
                        put("title", m.title)
                        put("date", m.releaseDate)
                        put("poster", m.posterUrl.orEmpty())
                        put("genres", JSONArray(m.genres))
                        put("cast", JSONArray(m.cast))
                        put("url", m.imdbUrl)
                    }
                )
            }
            arr.put(JSONObject().apply {
                put("label", grp.dateLabel)
                put("movies", mArr)
            })
        }
        return arr.toString()
    }

    private fun decodeCalendarCache(raw: String): List<ImdbCalendarGroup> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                val g = arr.optJSONObject(i) ?: continue
                val mArr = g.optJSONArray("movies") ?: continue
                val movies = buildList {
                    for (j in 0 until mArr.length()) {
                        val m = mArr.optJSONObject(j) ?: continue
                        add(
                            ImdbCalendarMovie(
                                imdbId = m.optString("id"),
                                title = m.optString("title"),
                                releaseDate = m.optString("date"),
                                posterUrl = m.optString("poster").takeIf { it.isNotBlank() },
                                genres = extractStringList(m.optJSONArray("genres")),
                                cast = extractStringList(m.optJSONArray("cast")),
                                imdbUrl = m.optString("url", ApiConstants.IMDB_CALENDAR_URL)
                            )
                        )
                    }
                }
                if (movies.isNotEmpty()) {
                    add(ImdbCalendarGroup(dateLabel = g.optString("label"), movies = movies))
                }
            }
        }
    }.getOrDefault(emptyList())

    private fun encodeNewsCache(list: List<ImdbNewsItem>): String {
        val arr = JSONArray()
        list.forEach { n ->
            arr.put(
                JSONObject().apply {
                    put("id", n.id)
                    put("headline", n.headline)
                    put("summary", n.summary.orEmpty())
                    put("image", n.imageUrl.orEmpty())
                    put("source", n.source.orEmpty())
                    put("byline", n.byline.orEmpty())
                    put("date", n.publishedDate.orEmpty())
                    put("url", n.articleUrl)
                }
            )
        }
        return arr.toString()
    }

    private fun decodeNewsCache(raw: String): List<ImdbNewsItem> = runCatching {
        val arr = JSONArray(raw)
        buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    ImdbNewsItem(
                        id = o.optString("id"),
                        headline = o.optString("headline"),
                        summary = o.optString("summary").takeIf { it.isNotBlank() },
                        imageUrl = o.optString("image").takeIf { it.isNotBlank() },
                        source = o.optString("source").takeIf { it.isNotBlank() },
                        byline = o.optString("byline").takeIf { it.isNotBlank() },
                        publishedDate = o.optString("date").takeIf { it.isNotBlank() },
                        articleUrl = o.optString("url", ApiConstants.IMDB_MOVIE_NEWS_URL)
                    )
                )
            }
        }
    }.getOrDefault(emptyList())

    companion object {
        private const val KEY_BOX_OFFICE = "imdb_boxoffice_v1"
        private const val KEY_CALENDAR = "imdb_calendar_v1"
        private const val KEY_NEWS = "imdb_news_v1"

        private val USER_AGENTS = listOf(
            "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36",
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
        )
    }
}
