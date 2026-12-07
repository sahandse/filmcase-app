package com.example.core

object ApiConstants {
    const val BASE_HOST = "https://new.filmcase.ir"
    const val BASE_API_URL = "$BASE_HOST/api/v1"

    const val ENDPOINT_APP_CONFIG = "/app-config"
    const val ENDPOINT_HOME = "/home"
    const val ENDPOINT_TITLES = "/titles"
    const val ENDPOINT_MOVIES = "/titles?type=movie"
    const val ENDPOINT_SERIES = "/titles?type=series"
    const val ENDPOINT_GENRES = "/genres"

    const val CONNECT_TIMEOUT_SECONDS = 15L
    const val READ_TIMEOUT_SECONDS = 20L
    const val WRITE_TIMEOUT_SECONDS = 15L

    const val CONFIG_CACHE_TTL_MS = 15L * 60L * 1000L
    const val GENRES_CACHE_TTL_MS = 30L * 60L * 1000L
    const val IMDB_CACHE_TTL_MS = 15L * 60L * 1000L

    const val IMDB_BOX_OFFICE_URL = "https://www.imdb.com/chart/boxoffice/"
    const val IMDB_CALENDAR_URL = "https://www.imdb.com/calendar"
    const val IMDB_MOVIE_NEWS_URL = "https://www.imdb.com/news/movie"

    val DEBUG_PRESET_ENDPOINTS = listOf(
        ENDPOINT_APP_CONFIG,
        ENDPOINT_HOME,
        ENDPOINT_MOVIES,
        ENDPOINT_SERIES,
        ENDPOINT_GENRES
    )
}

object NavRoutes {
    const val ROUTE_SPLASH = "splash"
    const val ROUTE_HOME = "home"
    const val ROUTE_MOVIES = "movies"
    const val ROUTE_SERIES = "series"
    const val ROUTE_SEARCH = "search"
    const val ROUTE_DOWNLOADS = "downloads"
    const val ROUTE_WATCHLIST = "watchlist"
    const val ROUTE_WATCHED = "watched"
    const val ROUTE_PROFILE = "profile"
    const val ROUTE_SETTINGS = "settings"
    const val ROUTE_DETAIL = "detail"
    const val ROUTE_SEE_ALL = "see_all"
    const val ROUTE_PLAYER = "player"
    const val ROUTE_DEBUG = "debug"
    const val ROUTE_IMDB_HUB = "imdb_hub"
}
