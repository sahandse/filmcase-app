package com.example.core

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.example.MainActivity
import com.example.R
import com.example.data.library.UserLibraryRepository
import org.json.JSONObject
import java.util.concurrent.TimeUnit
import okhttp3.OkHttpClient
import okhttp3.Request

/**
 * Periodically checks the catalog for newly published episodes and posts a local
 * notification once per batch. The first run only records a baseline so users are
 * not notified about the whole back catalog on install.
 */
class NewEpisodesWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        // Respect the user's toggle even if the periodic worker was enqueued before it was turned off.
        val library = UserLibraryRepository(applicationContext)
        library.loadAll()
        if (!library.preferences.value.newEpisodesNotifications) return Result.success()

        val prefs = applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

        val body = runCatching {
            val client = OkHttpClient.Builder()
                .connectTimeout(ApiConstants.CONNECT_TIMEOUT_SECONDS, TimeUnit.SECONDS)
                .readTimeout(ApiConstants.READ_TIMEOUT_SECONDS, TimeUnit.SECONDS)
                .build()
            val request = Request.Builder()
                .url(ApiConstants.BASE_API_URL + ApiConstants.ENDPOINT_HOME)
                .header("Accept", "application/json")
                .build()
            client.newCall(request).execute().use { response ->
                if (!response.isSuccessful) return Result.retry()
                response.body?.string().orEmpty()
            }
        }.getOrElse { return Result.retry() }

        val episodes = runCatching {
            val root = JSONObject(body)
            val data = root.optJSONObject("data") ?: root
            data.optJSONArray("latest_episodes")
        }.getOrNull() ?: return Result.success()

        val seen = prefs.getString(KEY_SEEN_IDS, null)
            ?.split(",")
            ?.filter { it.isNotBlank() }
            ?.toSet()
            .orEmpty()

        val ids = mutableListOf<String>()
        val fresh = mutableListOf<String>()
        for (i in 0 until episodes.length()) {
            val episode = episodes.optJSONObject(i) ?: continue
            val id = episode.optString("id")
            if (id.isBlank()) continue
            ids.add(id)
            if (seen.isEmpty() || id in seen) continue
            val parent = episode.optJSONObject("title") ?: JSONObject()
            val parts = listOf(
                parent.optString("name"),
                episode.optString("label"),
                episode.optString("name")
            ).filter { it.isNotBlank() }
            if (parts.isNotEmpty()) fresh.add(parts.joinToString(" • "))
        }

        prefs.edit().putString(KEY_SEEN_IDS, ids.take(60).joinToString(",")).apply()

        if (fresh.isEmpty() || !canNotify()) return Result.success()

        postNotification(fresh)
        return Result.success()
    }

    private fun canNotify(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            applicationContext,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun postNotification(fresh: List<String>) {
        val manager = applicationContext
            .getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            manager.getNotificationChannel(CHANNEL_ID) == null
        ) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "قسمت‌های تازه",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply {
                    description = "اطلاع از انتشار قسمت‌های جدید سریال‌ها"
                }
            )
        }

        val intent = Intent(applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            applicationContext,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val lines = fresh.take(4)
        val notification = NotificationCompat.Builder(applicationContext, CHANNEL_ID)
            .setSmallIcon(R.drawable.filmcase_logo)
            .setContentTitle(if (fresh.size == 1) "قسمت جدید منتشر شد" else "${fresh.size} قسمت جدید منتشر شد")
            .setContentText(lines.first())
            .setStyle(NotificationCompat.BigTextStyle().bigText(lines.joinToString("\n")))
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        runCatching {
            NotificationManagerCompat.from(applicationContext).notify(NOTIF_ID, notification)
        }
    }

    companion object {
        private const val PREFS = "filmcase_notifications"
        private const val KEY_SEEN_IDS = "seen_episode_ids"
        private const val CHANNEL_ID = "new_episodes"
        private const val NOTIF_ID = 4101
        private const val WORK_NAME = "filmcase_new_episodes_check"

        fun setEnabled(context: Context, enabled: Boolean) {
            if (enabled) {
                schedule(context)
            } else {
                runCatching {
                    WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
                }
            }
        }

        fun schedule(context: Context) {
            val request = PeriodicWorkRequestBuilder<NewEpisodesWorker>(12, TimeUnit.HOURS)
                .setConstraints(
                    Constraints.Builder()
                        .setRequiredNetworkType(NetworkType.CONNECTED)
                        .build()
                )
                .build()
            runCatching {
                WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                    WORK_NAME,
                    ExistingPeriodicWorkPolicy.KEEP,
                    request
                )
            }
        }
    }
}
