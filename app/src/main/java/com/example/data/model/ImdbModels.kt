package com.example.data.model

enum class ImdbHubTab(val routeArg: String) {
    BOX_OFFICE("boxoffice"),
    CALENDAR("calendar"),
    NEWS("news");

    companion object {
        fun fromArg(arg: String?): ImdbHubTab {
            return entries.firstOrNull { it.routeArg.equals(arg, ignoreCase = true) } ?: BOX_OFFICE
        }
    }
}

data class ImdbBoxOfficeItem(
    val rank: Int,
    val imdbId: String,
    val title: String,
    val posterUrl: String? = null,
    val rating: String? = null,
    val weekendGross: String? = null,
    val totalGross: String? = null,
    val weeksReleased: Int? = null,
    val imdbUrl: String
)

data class ImdbCalendarMovie(
    val imdbId: String,
    val title: String,
    val releaseDate: String,
    val posterUrl: String? = null,
    val genres: List<String> = emptyList(),
    val cast: List<String> = emptyList(),
    val imdbUrl: String
)

data class ImdbCalendarGroup(
    val dateLabel: String,
    val movies: List<ImdbCalendarMovie>
)

data class ImdbNewsItem(
    val id: String,
    val headline: String,
    val summary: String? = null,
    val imageUrl: String? = null,
    val source: String? = null,
    val byline: String? = null,
    val publishedDate: String? = null,
    val articleUrl: String
)
