package com.example.filmcase

import android.content.ContentUris
import android.content.Context
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import androidx.tvprovider.media.tv.Channel
import androidx.tvprovider.media.tv.ChannelLogoUtils
import androidx.tvprovider.media.tv.PreviewProgram
import androidx.tvprovider.media.tv.TvContractCompat

object TvChannelsHelper {
    private const val CHANNEL_FEATURED = "filmcase_featured"
    private const val CHANNEL_LATEST = "filmcase_latest"

    fun syncChannels(
        context: Context,
        featured: List<Map<String, Any?>>,
        latest: List<Map<String, Any?>>,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        Thread {
            try {
                if (featured.isNotEmpty()) {
                    val featuredId = ensureChannel(
                        context,
                        internalId = CHANNEL_FEATURED,
                        displayName = "فیلم کیس • ویژه‌ها",
                        requestBrowsable = true,
                    )
                    if (featuredId > 0) {
                        replacePrograms(context, featuredId, featured)
                    }
                }
                if (latest.isNotEmpty()) {
                    val latestId = ensureChannel(
                        context,
                        internalId = CHANNEL_LATEST,
                        displayName = "فیلم کیس • جدیدترین‌ها",
                        requestBrowsable = featured.isEmpty(),
                    )
                    if (latestId > 0) {
                        replacePrograms(context, latestId, latest)
                    }
                }
            } catch (_: Throwable) {
                // Non-TV launchers or restricted boxes may not expose TvProvider.
            }
        }.start()
    }

    private fun ensureChannel(
        context: Context,
        internalId: String,
        displayName: String,
        requestBrowsable: Boolean,
    ): Long {
        val resolver = context.contentResolver
        val existingId = findChannelId(context, internalId)
        val channel = Channel.Builder()
            .setType(TvContractCompat.Channels.TYPE_PREVIEW)
            .setDisplayName(displayName)
            .setAppLinkIntentUri(Uri.parse("filmcase://open/home"))
            .setInternalProviderId(internalId)
            .build()

        val channelId = if (existingId > 0) {
            resolver.update(
                TvContractCompat.buildChannelUri(existingId),
                channel.toContentValues(),
                null,
                null,
            )
            existingId
        } else {
            val uri = resolver.insert(TvContractCompat.Channels.CONTENT_URI, channel.toContentValues())
            val id = uri?.let { ContentUris.parseId(it) } ?: -1L
            if (id > 0) {
                val logo = BitmapFactory.decodeResource(context.resources, R.drawable.filmcase_app_icon)
                if (logo != null) {
                    ChannelLogoUtils.storeChannelLogo(context, id, logo)
                }
                if (requestBrowsable) {
                    TvContractCompat.requestChannelBrowsable(context, id)
                }
            }
            id
        }
        return channelId
    }

    private fun findChannelId(context: Context, internalId: String): Long {
        val projection = arrayOf(
            TvContractCompat.Channels._ID,
            TvContractCompat.Channels.COLUMN_INTERNAL_PROVIDER_ID,
        )
        context.contentResolver.query(
            TvContractCompat.Channels.CONTENT_URI,
            projection,
            null,
            null,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getLong(0)
                val providerId = cursor.getString(1)
                if (providerId == internalId) return id
            }
        }
        return -1L
    }

    private fun replacePrograms(
        context: Context,
        channelId: Long,
        items: List<Map<String, Any?>>,
    ) {
        val resolver = context.contentResolver
        resolver.delete(
            TvContractCompat.buildPreviewProgramsUriForChannel(channelId),
            null,
            null,
        )

        val total = items.size
        items.forEachIndexed { index, item ->
            val slug = item["slug"]?.toString()?.trim().orEmpty()
            val title = item["title"]?.toString()?.trim().orEmpty()
            val image = item["image"]?.toString()?.trim().orEmpty()
            if (slug.isEmpty() || title.isEmpty() || image.isEmpty()) return@forEachIndexed

            val typeStr = item["type"]?.toString()?.trim().orEmpty()
            val description = item["description"]?.toString()?.trim().orEmpty()
            val programType = if (typeStr == "series") {
                TvContractCompat.PreviewPrograms.TYPE_TV_SERIES
            } else {
                TvContractCompat.PreviewPrograms.TYPE_MOVIE
            }

            val builder = PreviewProgram.Builder()
                .setChannelId(channelId)
                .setType(programType)
                .setTitle(title)
                .setPosterArtUri(Uri.parse(image))
                .setPosterArtAspectRatio(TvContractCompat.PreviewPrograms.ASPECT_RATIO_16_9)
                .setIntentUri(Uri.parse("filmcase://open/detail/$slug"))
                .setInternalProviderId(slug)
                .setWeight(total - index)

            if (description.isNotEmpty()) {
                builder.setDescription(description)
            }

            resolver.insert(
                TvContractCompat.PreviewPrograms.CONTENT_URI,
                builder.build().toContentValues(),
            )
        }
    }
}
