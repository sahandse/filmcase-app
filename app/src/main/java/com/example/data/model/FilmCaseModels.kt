package com.example.data.model

sealed interface UiState<out T> {
    data object Loading : UiState<Nothing>
    data class Success<T>(val data: T) : UiState<T>
    data object Empty : UiState<Nothing>
    data class Error(val message: String) : UiState<Nothing>
}

data class AppConfig(
    val appName: String? = null,
    val latestVersion: String? = null,
    val minVersion: String? = null,
    val minVersionCode: Int? = null,
    val forceUpdate: Boolean = false,
    val updateMessage: String? = null,
    val updateUrl: String? = null,
    val maintenanceMode: Boolean = false,
    val maintenanceMessage: String? = null
)

data class Genre(
    val id: String,
    val slug: String? = null,
    val name: String
)

data class StreamSource(
    val label: String,
    val url: String,
    val quality: String? = null,
    val format: String? = null,
    val isDubbed: Boolean = false,
    val isSubtitled: Boolean = false,
    val audioTag: String? = null,
    val fileSize: String? = null
) {
    val effectiveAudioTag: String?
        get() = audioTag?.takeIf { it.isNotBlank() } ?: when {
            isDubbed && isSubtitled -> "دوبله و زیرنویس"
            isDubbed -> "دوبله فارسی"
            isSubtitled -> "زیرنویس فارسی"
            else -> null
        }
}

data class SubtitleTrack(
    val label: String,
    val language: String? = null,
    val url: String
)

data class EpisodeItem(
    val id: String,
    val seasonNumber: Int,
    val episodeNumber: Int,
    val title: String,
    val duration: String? = null,
    val thumbnailUrl: String? = null,
    val overview: String? = null,
    val streams: List<StreamSource> = emptyList(),
    val subtitles: List<SubtitleTrack> = emptyList()
) {
    val hasDubbedStreams: Boolean
        get() = streams.any { it.isDubbed }

    val hasSubtitledStreams: Boolean
        get() = streams.any { it.isSubtitled } || subtitles.isNotEmpty()
}

data class SeasonItem(
    val id: String,
    val seasonNumber: Int,
    val title: String,
    val episodes: List<EpisodeItem> = emptyList()
) {
    val hasDubbedStreams: Boolean
        get() = episodes.any { it.hasDubbedStreams }

    val hasSubtitledStreams: Boolean
        get() = episodes.any { it.hasSubtitledStreams }
}

data class PersonCredit(
    val name: String,
    val role: String? = null,
    val avatarUrl: String? = null
)

data class MediaTitle(
    val id: String,
    val slug: String? = null,
    val titleFa: String? = null,
    val titleEn: String? = null,
    val type: String? = null,
    val posterUrl: String? = null,
    val backdropUrl: String? = null,
    val year: String? = null,
    val rating: String? = null,
    val duration: String? = null,
    val country: String? = null,
    val summary: String? = null,
    val genres: List<String> = emptyList(),
    val isDubbed: Boolean = false,
    val hasSubtitle: Boolean = false,
    val trailerUrl: String? = null,
    val cast: List<PersonCredit> = emptyList(),
    val related: List<MediaTitle> = emptyList(),
    val streams: List<StreamSource> = emptyList(),
    val subtitles: List<SubtitleTrack> = emptyList(),
    val seasons: List<SeasonItem> = emptyList(),
    val rawJson: String? = null
) {
    val displayTitle: String
        get() = titleFa?.takeIf { it.isNotBlank() }
            ?: titleEn?.takeIf { it.isNotBlank() }
            ?: slug?.takeIf { it.isNotBlank() }
            ?: "بدون عنوان"

    val secondaryTitle: String?
        get() = titleEn?.takeIf { it.isNotBlank() && !it.equals(displayTitle, ignoreCase = true) }

    val isSeries: Boolean
        get() {
            val t = type?.lowercase().orEmpty()
            return t.contains("series") || t.contains("tv") || t.contains("show") ||
                t.contains("serial") || seasons.isNotEmpty()
        }

    val bestBannerImage: String?
        get() = backdropUrl?.takeIf { it.isNotBlank() } ?: posterUrl?.takeIf { it.isNotBlank() }

    val bestPosterImage: String?
        get() = posterUrl?.takeIf { it.isNotBlank() } ?: backdropUrl?.takeIf { it.isNotBlank() }

    val detailKey: String
        get() = id.ifBlank { slug.orEmpty().ifBlank { displayTitle.hashCode().toString() } }

    val numericRating: Double
        get() = rating?.replace(",", ".")?.toDoubleOrNull() ?: 0.0

    val numericYear: Int
        get() = year?.filter(Char::isDigit)?.take(4)?.toIntOrNull() ?: 0

    val numericDurationMinutes: Int
        get() {
            val raw = duration?.trim().orEmpty()
            if (raw.isBlank()) return 0
            val normalized = raw
                .replace('۰', '0').replace('۱', '1').replace('۲', '2')
                .replace('۳', '3').replace('۴', '4').replace('۵', '5')
                .replace('۶', '6').replace('۷', '7').replace('۸', '8')
                .replace('۹', '9')
                .lowercase()

            // Handle HH:MM(:SS)
            if (normalized.contains(":")) {
                val parts = normalized.split(":").mapNotNull { it.filter(Char::isDigit).toIntOrNull() }
                if (parts.size >= 2) return parts[0] * 60 + parts[1]
            }

            val numbers = Regex("\\d+").findAll(normalized).mapNotNull { it.value.toIntOrNull() }.toList()
            if (numbers.isEmpty()) return 0

            val hasHourWord = normalized.contains("h") || normalized.contains("ساعت")
            val hasMinWord = normalized.contains("m") || normalized.contains("دقیقه")
            return when {
                hasHourWord && numbers.size >= 2 -> numbers[0] * 60 + numbers[1]
                hasHourWord && !hasMinWord -> numbers[0] * 60
                else -> numbers[0]
            }
        }

    val effectiveHasDubbed: Boolean
        get() = isDubbed || streams.any { it.isDubbed } ||
            seasons.any { s -> s.episodes.any { e -> e.streams.any { it.isDubbed } } }

    val effectiveHasSubtitle: Boolean
        get() = hasSubtitle || subtitles.isNotEmpty() || streams.any { it.isSubtitled } ||
            seasons.any { s -> s.episodes.any { e -> e.subtitles.isNotEmpty() || e.streams.any { it.isSubtitled } } }

    val isKidsFriendly: Boolean
        get() {
            val corpus = (genres + listOfNotNull(titleFa, titleEn, summary)).joinToString(" ").lowercase()
            return KIDS_KEYWORDS.any { corpus.contains(it) }
        }

    companion object {
        private val KIDS_KEYWORDS = listOf(
            "انیمیشن", "کودک", "کارتون", "خانوادگی", "نوجوان", "انیمه",
            "animation", "kids", "family", "cartoon", "anime", "children"
        )
    }
}

data class UserTitleReview(
    val titleKey: String,
    val rating: Int = 0,
    val note: String = "",
    val updatedAtMs: Long = System.currentTimeMillis()
)

data class HomeRow(
    val id: String,
    val title: String,
    val slug: String? = null,
    val typeFilter: String? = null,
    val genreFilter: String? = null,
    val seeAllUrl: String? = null,
    val items: List<MediaTitle> = emptyList()
)

data class HomeFeed(
    val banners: List<MediaTitle> = emptyList(),
    val rows: List<HomeRow> = emptyList()
) {
    val isEmpty: Boolean
        get() = banners.isEmpty() && rows.all { it.items.isEmpty() }
}

data class PaginatedTitles(
    val items: List<MediaTitle>,
    val currentPage: Int,
    val nextPageUrl: String? = null,
    val hasMore: Boolean = false
)

data class RawApiResponse(
    val endpoint: String,
    val requestUrl: String,
    val statusCode: Int,
    val durationMs: Long,
    val rawBody: String,
    val prettyBody: String,
    val errorMessage: String? = null,
    val fetchedAtMs: Long = System.currentTimeMillis()
) {
    val isSuccessful: Boolean
        get() = errorMessage == null && statusCode in 200..299
}

data class PlaybackPayload(
    val titleKey: String = "",
    val title: String,
    val subtitle: String? = null,
    val posterUrl: String? = null,
    val backdropUrl: String? = null,
    val streams: List<StreamSource>,
    val subtitles: List<SubtitleTrack> = emptyList(),
    val initialStreamIndex: Int = 0,
    val resumePositionMs: Long = 0L,
    val nextEpisodes: List<PlaybackPayload> = emptyList()
)

data class WatchProgressEntry(
    val titleKey: String,
    val title: String,
    val subtitle: String? = null,
    val posterUrl: String? = null,
    val backdropUrl: String? = null,
    val streamUrl: String,
    val streamLabel: String = "پخش اصلی",
    val positionMs: Long,
    val durationMs: Long,
    val updatedAtMs: Long = System.currentTimeMillis()
) {
    val progressFraction: Float
        get() = if (durationMs > 0L) {
            (positionMs.toFloat() / durationMs.toFloat()).coerceIn(0f, 1f)
        } else 0f

    val remainingMinutes: Int
        get() = (((durationMs - positionMs).coerceAtLeast(0L)) / 60_000L).toInt()
}

enum class SubtitleColorPreset { WHITE, YELLOW, ORANGE }
enum class SubtitleBgPreset { TRANSPARENT, SEMI_DARK, SOLID_DARK }

data class AppPreferences(
    val defaultQuality: String = "AUTO",
    val wifiOnlyDownloads: Boolean = false,
    val autoNextEpisode: Boolean = true,
    val subtitleSizeSp: Float = 20f,
    val subtitleColor: SubtitleColorPreset = SubtitleColorPreset.WHITE,
    val subtitleBg: SubtitleBgPreset = SubtitleBgPreset.SEMI_DARK,
    val kidsModeEnabled: Boolean = false,
    val parentalPin: String = "1234",
    val newEpisodesNotifications: Boolean = true,
    val forceTvMode: Boolean = false
)

enum class DownloadStatus {
    PENDING,
    RUNNING,
    PAUSED,
    COMPLETED,
    FAILED
}

data class DownloadEntry(
    val id: String,
    val downloadManagerId: Long,
    val title: String,
    val subtitle: String? = null,
    val posterUrl: String? = null,
    val qualityLabel: String,
    val audioTag: String? = null,
    val sourceUrl: String,
    val localFilePath: String,
    val status: DownloadStatus = DownloadStatus.PENDING,
    val downloadedBytes: Long = 0L,
    val totalBytes: Long = 0L,
    val createdAtMs: Long = System.currentTimeMillis(),
    val subtitleUrl: String? = null,
    val wifiOnly: Boolean = false
) {
    val progressFraction: Float
        get() = if (totalBytes > 0L) {
            (downloadedBytes.toFloat() / totalBytes.toFloat()).coerceIn(0f, 1f)
        } else if (status == DownloadStatus.COMPLETED) 1f else 0f

    val progressPercent: Int
        get() = (progressFraction * 100f).toInt().coerceIn(0, 100)
}

