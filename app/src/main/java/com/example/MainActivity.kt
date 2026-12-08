package com.example

import android.Manifest
import android.content.Context
import android.app.SearchManager
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.mutableStateOf
import androidx.lifecycle.lifecycleScope
import com.example.core.ApiClient
import com.example.core.NetworkMonitor
import com.example.core.WatchNextChannel
import com.example.core.NewEpisodesWorker
import com.example.data.cache.SimpleDiskCache
import com.example.data.download.DownloadRepository
import com.example.data.library.UserLibraryRepository
import com.example.data.repository.FilmCaseRepository
import com.example.data.repository.ImdbRepository
import com.example.ui.FilmCaseApp
import com.example.ui.theme.FilmCaseTheme
import kotlinx.coroutines.launch

private object FilmCaseServiceLocator {
    @Volatile
    private var repository: FilmCaseRepository? = null

    @Volatile
    private var downloadRepository: DownloadRepository? = null

    @Volatile
    private var userLibrary: UserLibraryRepository? = null

    @Volatile
    private var networkMonitor: NetworkMonitor? = null

    @Volatile
    private var diskCache: SimpleDiskCache? = null

    @Volatile
    private var imdbRepository: ImdbRepository? = null

    private fun provideDiskCache(context: Context): SimpleDiskCache {
        return diskCache ?: synchronized(this) {
            diskCache ?: SimpleDiskCache(context.applicationContext).also { diskCache = it }
        }
    }

    fun provideRepository(context: Context): FilmCaseRepository {
        return repository ?: synchronized(this) {
            repository ?: FilmCaseRepository(
                apiClient = ApiClient(),
                cache = provideDiskCache(context)
            ).also { repository = it }
        }
    }

    fun provideImdbRepository(context: Context): ImdbRepository {
        return imdbRepository ?: synchronized(this) {
            imdbRepository ?: ImdbRepository(
                cache = provideDiskCache(context)
            ).also { imdbRepository = it }
        }
    }

    fun provideDownloadRepository(context: Context): DownloadRepository {
        return downloadRepository ?: synchronized(this) {
            downloadRepository ?: DownloadRepository(context.applicationContext).also {
                downloadRepository = it
            }
        }
    }

    fun provideUserLibrary(context: Context): UserLibraryRepository {
        return userLibrary ?: synchronized(this) {
            userLibrary ?: UserLibraryRepository(context.applicationContext).also {
                userLibrary = it
            }
        }
    }

    fun provideNetworkMonitor(context: Context): NetworkMonitor {
        return networkMonitor ?: synchronized(this) {
            networkMonitor ?: NetworkMonitor(context.applicationContext).also {
                networkMonitor = it
            }
        }
    }
}

class MainActivity : ComponentActivity() {
    // Hold requests that can arrive again while the app is already running (the activity
    // is singleTop). They live across onNewIntent so the UI reacts to the newest one.
    private val pendingSearchQuery = mutableStateOf<String?>(null)
    private val pendingDeepLinkKey = mutableStateOf<String?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT)
        )
        val repository = FilmCaseServiceLocator.provideRepository(applicationContext)
        val imdbRepository = FilmCaseServiceLocator.provideImdbRepository(applicationContext)
        val downloadRepository = FilmCaseServiceLocator.provideDownloadRepository(applicationContext)
        val userLibrary = FilmCaseServiceLocator.provideUserLibrary(applicationContext)
        val networkMonitor = FilmCaseServiceLocator.provideNetworkMonitor(applicationContext)
        pendingDeepLinkKey.value = extractDeepLinkKey(intent)
        pendingSearchQuery.value = extractSearchQuery(intent)
        lifecycleScope.launch {
            userLibrary.loadAll()
            val notificationsEnabled = userLibrary.preferences.value.newEpisodesNotifications
            NewEpisodesWorker.setEnabled(applicationContext, notificationsEnabled)
            if (notificationsEnabled) requestNotificationPermissionIfNeeded()
            WatchNextChannel.observeAndSync(applicationContext, userLibrary)
        }

        setContent {
            FilmCaseTheme {
                FilmCaseApp(
                    repository = repository,
                    imdbRepository = imdbRepository,
                    downloadRepository = downloadRepository,
                    userLibrary = userLibrary,
                    networkMonitor = networkMonitor,
                    initialDeepLinkKey = pendingDeepLinkKey.value,
                    initialSearchQuery = pendingSearchQuery.value,
                    onSearchQueryConsumed = { pendingSearchQuery.value = null }
                )
            }
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4101)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // The activity is singleTop, so a search or a link fired while the app is open
        // arrives here instead of a fresh onCreate.
        extractSearchQuery(intent)?.let { pendingSearchQuery.value = it }
        extractDeepLinkKey(intent)?.let { pendingDeepLinkKey.value = it }
    }

    private fun extractSearchQuery(intent: Intent?): String? {
        val action = intent?.action ?: return null
        if (action != Intent.ACTION_SEARCH &&
            action != MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH
        ) {
            return null
        }
        val query = intent.getStringExtra(SearchManager.QUERY)
            ?: intent.getStringExtra(Intent.EXTRA_TEXT)
        return query?.trim()?.takeIf { it.isNotEmpty() }
    }

    private fun extractDeepLinkKey(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val uri = intent.data ?: return null
        if (!uri.host.equals("new.filmcase.ir", ignoreCase = true)) return null
        val segments = uri.pathSegments.orEmpty().filter { it.isNotBlank() }
        if (segments.isEmpty()) return null
        val last = segments.last()
        val ignored = setOf("home", "movies", "series", "search", "api", "v1")
        return last.takeIf { it.lowercase() !in ignored }
    }
}
