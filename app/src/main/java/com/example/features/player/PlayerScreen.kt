package com.example.features.player

import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Context
import android.content.ContextWrapper
import android.content.pm.ActivityInfo
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.util.Rational
import android.util.TypedValue
import android.view.WindowManager
import androidx.annotation.OptIn
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.AspectRatio
import androidx.compose.material.icons.rounded.Bedtime
import androidx.compose.material.icons.rounded.ClosedCaption
import androidx.compose.material.icons.rounded.Forward10
import androidx.compose.material.icons.rounded.HighQuality
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.LockOpen
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PictureInPictureAlt
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.RecordVoiceOver
import androidx.compose.material.icons.rounded.Replay10
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material.icons.rounded.Subtitles
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.res.ResourcesCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.CaptionStyleCompat
import androidx.media3.ui.PlayerView
import com.example.R
import com.example.data.model.AppPreferences
import com.example.data.model.PlaybackPayload
import com.example.data.model.StreamSource
import com.example.data.model.SubtitleBgPreset
import com.example.data.model.SubtitleColorPreset
import com.example.data.model.SubtitleTrack
import com.example.data.model.WatchProgressEntry
import com.example.ui.components.ErrorStateView
import com.example.ui.theme.ObsidianBlack
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private enum class PlayerSheetType { NONE, SPEED, QUALITY, AUDIO, SUBTITLE, SUBTITLE_STYLE, SLEEP_TIMER }

private data class HlsQualityOption(
    val label: String,
    val height: Int,
    val groupIndex: Int,
    val trackIndex: Int
)

private data class AudioTrackOption(
    val label: String,
    val groupIndex: Int,
    val trackIndex: Int
)

@OptIn(UnstableApi::class)
@Composable
fun PlayerScreen(
    payload: PlaybackPayload?,
    preferences: AppPreferences,
    onUpdatePreferences: ((AppPreferences) -> AppPreferences) -> Unit,
    onSaveProgress: (WatchProgressEntry) -> Unit,
    onBack: () -> Unit
) {
    val context = LocalContext.current
    val activity = remember(context) { context.findActivity() }
    val haptic = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()
    val audioManager = remember(context) {
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    // Immersive fullscreen landscape mode while player is active
    DisposableEffect(activity) {
        val window = activity?.window
        val prevOrientation = activity?.requestedOrientation ?: ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
        window?.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val controller = window?.let { WindowCompat.getInsetsController(it, it.decorView) }
        controller?.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        controller?.hide(WindowInsetsCompat.Type.systemBars())

        onDispose {
            controller?.show(WindowInsetsCompat.Type.systemBars())
            window?.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            activity?.requestedOrientation = prevOrientation
        }
    }

    var activePayload by remember(payload) { mutableStateOf(payload) }

    val currentPayload = activePayload
    if (currentPayload == null || currentPayload.streams.isEmpty()) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Color.Black),
            contentAlignment = Alignment.Center
        ) {
            ErrorStateView(
                message = stringResource(R.string.detail_no_stream_available),
                onRetry = onBack
            )
        }
        return
    }

    val preferredStreamIndex = remember(currentPayload, preferences.defaultQuality) {
        if (preferences.defaultQuality != "AUTO") {
            val match = currentPayload.streams.indexOfFirst {
                it.label.contains(preferences.defaultQuality, ignoreCase = true) ||
                    it.quality?.contains(preferences.defaultQuality, ignoreCase = true) == true
            }
            if (match >= 0) match else currentPayload.initialStreamIndex.coerceIn(0, currentPayload.streams.lastIndex)
        } else {
            currentPayload.initialStreamIndex.coerceIn(0, currentPayload.streams.lastIndex)
        }
    }

    var currentStreamIndex by remember(currentPayload) { mutableIntStateOf(preferredStreamIndex) }
    var playbackSpeed by remember { mutableFloatStateOf(1.0f) }
    var selectedSubtitleIndex by remember { mutableIntStateOf(-1) }
    var hlsQualities by remember { mutableStateOf<List<HlsQualityOption>>(emptyList()) }
    var selectedHlsHeight by remember { mutableIntStateOf(-1) }
    var audioTracks by remember { mutableStateOf<List<AudioTrackOption>>(emptyList()) }
    var selectedAudioIndex by remember { mutableIntStateOf(-1) }
    var activeSheet by remember { mutableStateOf(PlayerSheetType.NONE) }
    var resizeMode by remember { mutableIntStateOf(AspectRatioFrameLayout.RESIZE_MODE_FIT) }

    var isPlaying by remember { mutableStateOf(true) }
    var isBuffering by remember { mutableStateOf(true) }
    var currentPosMs by remember { mutableLongStateOf(0L) }
    var durationMs by remember { mutableLongStateOf(0L) }
    var isScrubbing by remember { mutableStateOf(false) }
    var scrubPosMs by remember { mutableLongStateOf(0L) }
    var controlsVisible by remember { mutableStateOf(true) }
    var isLocked by remember { mutableStateOf(false) }
    var feedbackPillText by remember { mutableStateOf<String?>(null) }
    var playerError by remember { mutableStateOf<String?>(null) }

    // Brightness / Volume gesture HUD
    var gestureHudIsBrightness by remember { mutableStateOf(true) }
    var gestureHudLevel by remember { mutableFloatStateOf(0.5f) }
    var gestureHudVisible by remember { mutableStateOf(false) }

    // Auto-next episode countdown & Skip Intro
    var autoNextDismissed by remember(currentPayload) { mutableStateOf(false) }
    var autoNextCountdown by remember(currentPayload) { mutableIntStateOf(5) }
    var autoNextActive by remember(currentPayload) { mutableStateOf(false) }
    var skipIntroDismissed by remember(currentPayload) { mutableStateOf(false) }

    // Sleep timer: >0 = remaining minutes, -1 = end of current episode, 0 = off
    var sleepTimerMinutesLeft by remember { mutableIntStateOf(0) }
    var sleepOnEpisodeEnd by remember { mutableStateOf(false) }
    var resumeNoticeMinute by remember { mutableIntStateOf(-1) }
    val sleepTriggeredMsg = stringResource(R.string.player_sleep_triggered)

    val inPipMode = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
        (activity?.isInPictureInPictureMode == true)

    val exoPlayer = remember(context) {
        ExoPlayer.Builder(context).build().apply {
            playWhenReady = true
        }
    }

    // Audio focus handling (TV / multi-app coexistence)
    DisposableEffect(exoPlayer, audioManager) {
        val focusListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
            when (focusChange) {
                AudioManager.AUDIOFOCUS_LOSS,
                AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> exoPlayer.pause()
            }
        }
        val request = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(
                    android.media.AudioAttributes.Builder()
                        .setUsage(android.media.AudioAttributes.USAGE_MEDIA)
                        .setContentType(android.media.AudioAttributes.CONTENT_TYPE_MOVIE)
                        .build()
                )
                .setOnAudioFocusChangeListener(focusListener)
                .build()
        } else null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && request != null) {
            audioManager.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        }
        onDispose {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && request != null) {
                audioManager.abandonAudioFocusRequest(request)
            } else {
                @Suppress("DEPRECATION")
                audioManager.abandonAudioFocus(null)
            }
        }
    }

    fun persistCurrentProgress() {
        val dur = exoPlayer.duration.coerceAtLeast(durationMs)
        val pos = exoPlayer.currentPosition.coerceAtLeast(0L)
        val stream = currentPayload.streams.getOrNull(currentStreamIndex) ?: return
        if (currentPayload.titleKey.isNotBlank() && pos >= 3_000L) {
            onSaveProgress(
                WatchProgressEntry(
                    titleKey = currentPayload.titleKey,
                    title = currentPayload.title,
                    subtitle = currentPayload.subtitle,
                    posterUrl = currentPayload.posterUrl,
                    backdropUrl = currentPayload.backdropUrl,
                    streamUrl = stream.url,
                    streamLabel = stream.label,
                    positionMs = pos,
                    durationMs = dur
                )
            )
        }
    }

    fun advanceToNextEpisode() {
        val next = currentPayload.nextEpisodes.firstOrNull() ?: return
        persistCurrentProgress()
        autoNextActive = false
        autoNextDismissed = false
        activePayload = next
    }

    fun buildMediaItem(stream: StreamSource, subtitles: List<SubtitleTrack>): MediaItem {
        val builder = MediaItem.Builder().setUri(Uri.parse(stream.url))
        if (subtitles.isNotEmpty()) {
            val configs = subtitles.map { sub ->
                val mime = when {
                    sub.url.contains(".srt", ignoreCase = true) -> MimeTypes.APPLICATION_SUBRIP
                    sub.url.contains(".ttml", ignoreCase = true) -> MimeTypes.APPLICATION_TTML
                    else -> MimeTypes.TEXT_VTT
                }
                MediaItem.SubtitleConfiguration.Builder(Uri.parse(sub.url))
                    .setMimeType(mime)
                    .setLanguage(sub.language ?: "fa")
                    .setLabel(sub.label)
                    .build()
            }
            builder.setSubtitleConfigurations(configs)
        }
        return builder.build()
    }

    // Load or switch stream (with auto-resume on first load or position preserve on quality switch)
    var lastLoadedKey by remember { mutableStateOf("") }
    LaunchedEffect(currentPayload, currentStreamIndex) {
        val sameEpisode = lastLoadedKey == "${currentPayload.titleKey}_${currentPayload.subtitle}"
        val resumePosition = if (sameEpisode) {
            exoPlayer.currentPosition.coerceAtLeast(0L)
        } else {
            currentPayload.resumePositionMs.coerceAtLeast(0L)
        }
        lastLoadedKey = "${currentPayload.titleKey}_${currentPayload.subtitle}"
        val shouldPlay = exoPlayer.playWhenReady
        playerError = null
        isBuffering = true
        val stream = currentPayload.streams[currentStreamIndex]
        exoPlayer.setMediaItem(buildMediaItem(stream, currentPayload.subtitles))
        exoPlayer.prepare()
        if (resumePosition > 1000L) {
            exoPlayer.seekTo(resumePosition)
            if (!sameEpisode && resumePosition >= 60_000L) {
                resumeNoticeMinute = (resumePosition / 60_000L).toInt()
            }
        }
        exoPlayer.playbackParameters = PlaybackParameters(playbackSpeed)
        exoPlayer.playWhenReady = shouldPlay
    }

    // Listener for player state, tracks, and errors
    DisposableEffect(exoPlayer) {
        val listener = object : Player.Listener {
            override fun onIsPlayingChanged(playing: Boolean) {
                isPlaying = playing
                if (!playing) persistCurrentProgress()
            }

            override fun onPlaybackStateChanged(playbackState: Int) {
                isBuffering = playbackState == Player.STATE_BUFFERING
                if (playbackState == Player.STATE_READY) {
                    durationMs = exoPlayer.duration.coerceAtLeast(0L)
                }
                if (playbackState == Player.STATE_ENDED) {
                    persistCurrentProgress()
                    if (sleepOnEpisodeEnd) {
                        sleepOnEpisodeEnd = false
                        exoPlayer.pause()
                        feedbackPillText = sleepTriggeredMsg
                        return
                    }
                    if (preferences.autoNextEpisode &&
                        currentPayload.nextEpisodes.isNotEmpty() &&
                        !autoNextDismissed
                    ) {
                        autoNextActive = true
                    }
                }
            }

            override fun onTracksChanged(tracks: Tracks) {
                val discovered = mutableListOf<HlsQualityOption>()
                val seenHeights = mutableSetOf<Int>()
                val discoveredAudio = mutableListOf<AudioTrackOption>()
                tracks.groups.forEachIndexed { gIdx, group ->
                    if (group.type == C.TRACK_TYPE_VIDEO) {
                        for (tIdx in 0 until group.length) {
                            val format = group.getTrackFormat(tIdx)
                            val h = format.height
                            if (h > 0 && group.isTrackSupported(tIdx) && seenHeights.add(h)) {
                                discovered.add(
                                    HlsQualityOption(
                                        label = "${h}p",
                                        height = h,
                                        groupIndex = gIdx,
                                        trackIndex = tIdx
                                    )
                                )
                            }
                        }
                    } else if (group.type == C.TRACK_TYPE_AUDIO) {
                        for (tIdx in 0 until group.length) {
                            if (!group.isTrackSupported(tIdx)) continue
                            val format = group.getTrackFormat(tIdx)
                            val lang = format.language?.lowercase().orEmpty()
                            val friendlyLabel = format.label?.takeIf { it.isNotBlank() }
                                ?: when {
                                    lang.startsWith("fa") || lang.startsWith("per") -> "دوبله فارسی"
                                    lang.startsWith("en") -> "زبان اصلی (انگلیسی)"
                                    lang.isNotBlank() -> "صدا (${lang.uppercase()})"
                                    else -> "ترک صوتی ${discoveredAudio.size + 1}"
                                }
                            discoveredAudio.add(
                                AudioTrackOption(
                                    label = friendlyLabel,
                                    groupIndex = gIdx,
                                    trackIndex = tIdx
                                )
                            )
                        }
                    }
                }
                hlsQualities = discovered.sortedByDescending { it.height }
                audioTracks = discoveredAudio
            }

            override fun onPlayerError(error: PlaybackException) {
                isBuffering = false
                playerError = error.localizedMessage ?: "پخش این لینک امکان‌پذیر نیست."
            }
        }
        exoPlayer.addListener(listener)
        onDispose {
            persistCurrentProgress()
            exoPlayer.removeListener(listener)
            exoPlayer.release()
        }
    }

    // Periodic progress ticker + auto-save every 5 seconds + auto-next check
    LaunchedEffect(exoPlayer, currentPayload, preferences.autoNextEpisode) {
        var tickCount = 0
        while (true) {
            if (!isScrubbing) {
                currentPosMs = exoPlayer.currentPosition.coerceAtLeast(0L)
                val dur = exoPlayer.duration
                if (dur > 0L) durationMs = dur
                if (preferences.autoNextEpisode &&
                    currentPayload.nextEpisodes.isNotEmpty() &&
                    !autoNextDismissed &&
                    !autoNextActive &&
                    dur > 30_000L &&
                    dur - currentPosMs in 1L..10_000L
                ) {
                    autoNextActive = true
                }
            }
            tickCount++
            if (tickCount % 10 == 0 && exoPlayer.isPlaying) {
                persistCurrentProgress()
            }
            delay(500L)
        }
    }

    // Auto-Next 5-second countdown
    LaunchedEffect(autoNextActive, currentPayload) {
        if (autoNextActive && currentPayload.nextEpisodes.isNotEmpty()) {
            autoNextCountdown = 5
            while (autoNextCountdown > 0 && autoNextActive) {
                delay(1000L)
                autoNextCountdown--
            }
            if (autoNextActive) {
                advanceToNextEpisode()
            }
        }
    }

    // Auto-hide controls after 3.5 seconds when playing
    LaunchedEffect(controlsVisible, isPlaying, activeSheet, isLocked) {
        if (controlsVisible && isPlaying && activeSheet == PlayerSheetType.NONE && !isLocked) {
            delay(3500L)
            controlsVisible = false
        }
    }

    // Sleep Timer minute-by-minute countdown
    LaunchedEffect(sleepTimerMinutesLeft) {
        if (sleepTimerMinutesLeft > 0) {
            delay(60_000L)
            val next = sleepTimerMinutesLeft - 1
            sleepTimerMinutesLeft = next
            if (next == 0) {
                exoPlayer.pause()
                persistCurrentProgress()
                feedbackPillText = sleepTriggeredMsg
            }
        }
    }

    LaunchedEffect(feedbackPillText) {
        if (feedbackPillText != null) {
            delay(900L)
            feedbackPillText = null
        }
    }

    fun applyAudioSelection(index: Int) {
        selectedAudioIndex = index
        val builder = exoPlayer.trackSelectionParameters.buildUpon()
        if (index < 0) {
            builder.clearOverridesOfType(C.TRACK_TYPE_AUDIO)
        } else {
            val opt = audioTracks.getOrNull(index)
            val group = opt?.let { exoPlayer.currentTracks.groups.getOrNull(it.groupIndex) }
            if (opt != null && group != null) {
                builder.setOverrideForType(
                    TrackSelectionOverride(group.mediaTrackGroup, listOf(opt.trackIndex))
                )
            }
        }
        exoPlayer.trackSelectionParameters = builder.build()
    }

    fun applySubtitleSelection(index: Int) {
        selectedSubtitleIndex = index
        val paramsBuilder = exoPlayer.trackSelectionParameters.buildUpon()
        if (index < 0) {
            paramsBuilder.setTrackTypeDisabled(C.TRACK_TYPE_TEXT, true)
            paramsBuilder.clearOverridesOfType(C.TRACK_TYPE_TEXT)
        } else {
            paramsBuilder.setTrackTypeDisabled(C.TRACK_TYPE_TEXT, false)
            val textGroups = exoPlayer.currentTracks.groups.filter { it.type == C.TRACK_TYPE_TEXT }
            val targetGroup = textGroups.getOrNull(index)
            if (targetGroup != null) {
                paramsBuilder.setOverrideForType(
                    TrackSelectionOverride(targetGroup.mediaTrackGroup, listOf(0))
                )
            }
        }
        exoPlayer.trackSelectionParameters = paramsBuilder.build()
    }

    fun applyHlsQuality(option: HlsQualityOption?) {
        val builder = exoPlayer.trackSelectionParameters.buildUpon()
        if (option == null) {
            selectedHlsHeight = -1
            builder.clearOverridesOfType(C.TRACK_TYPE_VIDEO)
        } else {
            selectedHlsHeight = option.height
            val group = exoPlayer.currentTracks.groups.getOrNull(option.groupIndex)
            if (group != null) {
                builder.setOverrideForType(
                    TrackSelectionOverride(group.mediaTrackGroup, listOf(option.trackIndex))
                )
            }
        }
        exoPlayer.trackSelectionParameters = builder.build()
    }

    val aspectFitLabel = stringResource(R.string.player_aspect_fit)
    val aspectZoomLabel = stringResource(R.string.player_aspect_zoom)
    val aspectFillLabel = stringResource(R.string.player_aspect_fill)

    fun cycleAspectRatio() {
        resizeMode = when (resizeMode) {
            AspectRatioFrameLayout.RESIZE_MODE_FIT -> {
                feedbackPillText = aspectZoomLabel
                AspectRatioFrameLayout.RESIZE_MODE_ZOOM
            }
            AspectRatioFrameLayout.RESIZE_MODE_ZOOM -> {
                feedbackPillText = aspectFillLabel
                AspectRatioFrameLayout.RESIZE_MODE_FILL
            }
            else -> {
                feedbackPillText = aspectFitLabel
                AspectRatioFrameLayout.RESIZE_MODE_FIT
            }
        }
    }

    val vazirTypeface = remember(context) {
        runCatching { ResourcesCompat.getFont(context, R.font.vazirmatn) }.getOrNull()
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .pointerInput(isLocked) {
                detectTapGestures(
                    onTap = {
                        if (activeSheet != PlayerSheetType.NONE) {
                            activeSheet = PlayerSheetType.NONE
                        } else {
                            controlsVisible = !controlsVisible
                        }
                    },
                    onDoubleTap = { offset ->
                        if (!isLocked) {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            val isRightHalf = offset.x > size.width / 2f
                            if (isRightHalf) {
                                exoPlayer.seekTo(
                                    (exoPlayer.currentPosition + 10_000L)
                                        .coerceAtMost(durationMs.coerceAtLeast(Long.MAX_VALUE))
                                )
                                feedbackPillText = "+۱۰ ثانیه"
                            } else {
                                exoPlayer.seekTo((exoPlayer.currentPosition - 10_000L).coerceAtLeast(0L))
                                feedbackPillText = "-۱۰ ثانیه"
                            }
                        }
                    }
                )
            }
            .pointerInput(isLocked) {
                var isLeftSide = true
                var startLevel = 0.5f
                var accumulatedDelta = 0f
                detectVerticalDragGestures(
                    onDragStart = { startOffset ->
                        if (isLocked) return@detectVerticalDragGestures
                        isLeftSide = startOffset.x < size.width / 2f
                        accumulatedDelta = 0f
                        if (isLeftSide) {
                            val currentBright = activity?.window?.attributes?.screenBrightness ?: 0.5f
                            startLevel = if (currentBright < 0f) 0.5f else currentBright
                        } else {
                            val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                            val curVol = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                            startLevel = curVol.toFloat() / maxVol.toFloat()
                        }
                        gestureHudIsBrightness = isLeftSide
                        gestureHudLevel = startLevel
                        gestureHudVisible = true
                    },
                    onVerticalDrag = { _, dragAmount ->
                        if (isLocked) return@detectVerticalDragGestures
                        accumulatedDelta -= dragAmount / (size.height.coerceAtLeast(300).toFloat() * 0.65f)
                        val target = (startLevel + accumulatedDelta).coerceIn(0.02f, 1f)
                        gestureHudLevel = target
                        if (isLeftSide) {
                            activity?.window?.let { win ->
                                val lp = win.attributes
                                lp.screenBrightness = target
                                win.attributes = lp
                            }
                        } else {
                            val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                            val volIndex = (target * maxVol).toInt().coerceIn(0, maxVol)
                            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, volIndex, 0)
                        }
                    },
                    onDragEnd = {
                        scope.launch {
                            delay(500L)
                            gestureHudVisible = false
                        }
                    },
                    onDragCancel = { gestureHudVisible = false }
                )
            }
            .onKeyEvent { event ->
                if (event.type != KeyEventType.KeyDown) return@onKeyEvent false
                when (event.key) {
                    Key.MediaPlayPause, Key.MediaPlay, Key.MediaPause -> {
                        if (exoPlayer.isPlaying) exoPlayer.pause() else exoPlayer.play()
                        true
                    }
                    Key.MediaFastForward -> {
                        val target = exoPlayer.currentPosition + 10_000L
                        exoPlayer.seekTo(if (durationMs > 0) target.coerceAtMost(durationMs) else target)
                        feedbackPillText = "+۱۰ ثانیه"
                        true
                    }
                    Key.MediaRewind -> {
                        exoPlayer.seekTo((exoPlayer.currentPosition - 10_000L).coerceAtLeast(0L))
                        feedbackPillText = "-۱۰ ثانیه"
                        true
                    }
                    Key.DirectionRight -> {
                        if (!controlsVisible) {
                            val target = exoPlayer.currentPosition + 10_000L
                            exoPlayer.seekTo(if (durationMs > 0) target.coerceAtMost(durationMs) else target)
                            feedbackPillText = "+۱۰ ثانیه"
                            true
                        } else false
                    }
                    Key.DirectionLeft -> {
                        if (!controlsVisible) {
                            exoPlayer.seekTo((exoPlayer.currentPosition - 10_000L).coerceAtLeast(0L))
                            feedbackPillText = "-۱۰ ثانیه"
                            true
                        } else false
                    }
                    Key.Back -> {
                        if (activeSheet != PlayerSheetType.NONE) {
                            activeSheet = PlayerSheetType.NONE
                            true
                        } else if (controlsVisible) {
                            controlsVisible = false
                            true
                        } else {
                            persistCurrentProgress()
                            onBack()
                            true
                        }
                    }
                    Key.MediaNext, Key.MediaSkipForward -> {
                        if (currentPayload.nextEpisodes.isNotEmpty()) advanceToNextEpisode()
                        true
                    }
                    else -> false
                }
            }
            .testTag("player_root_container")
    ) {
        // Video Surface with dynamic ResizeMode & Vazirmatn Subtitle Styling
        AndroidView(
            factory = { ctx ->
                PlayerView(ctx).apply {
                    player = exoPlayer
                    useController = false
                    keepScreenOn = true
                }
            },
            update = { view ->
                view.player = exoPlayer
                view.resizeMode = resizeMode
                view.subtitleView?.let { subView ->
                    val fgColor = when (preferences.subtitleColor) {
                        SubtitleColorPreset.WHITE -> android.graphics.Color.WHITE
                        SubtitleColorPreset.YELLOW -> android.graphics.Color.parseColor("#FFD54F")
                        SubtitleColorPreset.ORANGE -> android.graphics.Color.parseColor("#FF7A00")
                    }
                    val bgColor = when (preferences.subtitleBg) {
                        SubtitleBgPreset.TRANSPARENT -> android.graphics.Color.TRANSPARENT
                        SubtitleBgPreset.SEMI_DARK -> android.graphics.Color.parseColor("#990A0A0A")
                        SubtitleBgPreset.SOLID_DARK -> android.graphics.Color.parseColor("#E60A0A0A")
                    }
                    subView.setStyle(
                        CaptionStyleCompat(
                            fgColor,
                            bgColor,
                            android.graphics.Color.TRANSPARENT,
                            CaptionStyleCompat.EDGE_TYPE_DROP_SHADOW,
                            android.graphics.Color.BLACK,
                            vazirTypeface
                        )
                    )
                    subView.setFixedTextSize(TypedValue.COMPLEX_UNIT_SP, preferences.subtitleSizeSp)
                }
            },
            modifier = Modifier.fillMaxSize()
        )

        LaunchedEffect(resumeNoticeMinute) {
            if (resumeNoticeMinute > 0) {
                delay(7_000L)
                resumeNoticeMinute = -1
            }
        }

        // "Continue from minute X" notice with a restart shortcut
        AnimatedVisibility(
            visible = resumeNoticeMinute > 0 && !inPipMode,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.TopCenter)
                .padding(top = 54.dp)
        ) {
            Surface(
                color = ObsidianBlack.copy(alpha = 0.88f),
                shape = RoundedCornerShape(12.dp),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.5f))
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                ) {
                    Text(
                        text = stringResource(R.string.player_resume_notice, resumeNoticeMinute),
                        style = MaterialTheme.typography.bodySmall,
                        color = Color.White
                    )
                    Surface(
                        onClick = {
                            exoPlayer.seekTo(0L)
                            resumeNoticeMinute = -1
                        },
                        color = MaterialTheme.colorScheme.primary,
                        shape = RoundedCornerShape(8.dp),
                        modifier = Modifier.testTag("player_restart_from_beginning")
                    ) {
                        Text(
                            text = stringResource(R.string.player_restart),
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onPrimary,
                            fontWeight = FontWeight.Bold,
                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp)
                        )
                    }
                }
            }
        }

        // Brightness / Volume Vertical HUD
        AnimatedVisibility(
            visible = gestureHudVisible && !inPipMode,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(if (gestureHudIsBrightness) Alignment.CenterStart else Alignment.CenterEnd)
                .padding(horizontal = 32.dp)
        ) {
            PlayerGestureHud(
                isBrightness = gestureHudIsBrightness,
                level = gestureHudLevel
            )
        }

        // Feedback pill (Double-tap seek / Aspect ratio)
        AnimatedVisibility(
            visible = feedbackPillText != null && !inPipMode,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier.align(Alignment.Center)
        ) {
            Surface(
                color = ObsidianBlack.copy(alpha = 0.82f),
                shape = RoundedCornerShape(14.dp),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.55f))
            ) {
                Text(
                    text = feedbackPillText.orEmpty(),
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp)
                )
            }
        }

        // Center Buffering Indicator
        if (isBuffering && playerError == null) {
            CircularProgressIndicator(
                color = MaterialTheme.colorScheme.primary,
                strokeWidth = 3.dp,
                modifier = Modifier
                    .align(Alignment.Center)
                    .size(44.dp)
            )
        }

        // Error Overlay
        if (playerError != null && !inPipMode) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(ObsidianBlack.copy(alpha = 0.9f))
            ) {
                ErrorStateView(
                    message = "${stringResource(R.string.player_error_title)}\n${playerError.orEmpty()}",
                    onRetry = {
                        playerError = null
                        exoPlayer.prepare()
                        exoPlayer.playWhenReady = true
                    },
                    secondaryActionLabel = stringResource(R.string.action_back),
                    onSecondaryAction = onBack
                )
            }
        }

        // Controls Overlay
        AnimatedVisibility(
            visible = controlsVisible && playerError == null && !inPipMode,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier.fillMaxSize()
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(
                        Brush.verticalGradient(
                            0.0f to ObsidianBlack.copy(alpha = 0.84f),
                            0.25f to Color.Transparent,
                            0.72f to Color.Transparent,
                            1.0f to ObsidianBlack.copy(alpha = 0.9f)
                        )
                    )
                    .padding(horizontal = 20.dp, vertical = 14.dp)
            ) {
                if (isLocked) {
                    Surface(
                        onClick = {
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            isLocked = false
                        },
                        color = ObsidianBlack.copy(alpha = 0.82f),
                        shape = RoundedCornerShape(12.dp),
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary),
                        modifier = Modifier
                            .align(Alignment.CenterStart)
                            .testTag("player_unlock_button")
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.LockOpen,
                                contentDescription = stringResource(R.string.player_unlock),
                                tint = MaterialTheme.colorScheme.primary
                            )
                            Text(
                                text = stringResource(R.string.player_unlock),
                                style = MaterialTheme.typography.labelLarge,
                                color = MaterialTheme.colorScheme.onBackground
                            )
                        }
                    }
                } else {
                    // Top bar: Back, Title, PiP, Aspect Ratio, Lock
                    Row(
                        modifier = Modifier
                            .align(Alignment.TopCenter)
                            .fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            modifier = Modifier.weight(1f)
                        ) {
                            IconButton(
                                onClick = {
                                    persistCurrentProgress()
                                    onBack()
                                },
                                modifier = Modifier.testTag("player_back_button")
                            ) {
                                Icon(
                                    imageVector = Icons.AutoMirrored.Rounded.ArrowBack,
                                    contentDescription = stringResource(R.string.action_back),
                                    tint = Color.White
                                )
                            }
                            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Text(
                                        text = currentPayload.title,
                                        style = MaterialTheme.typography.titleMedium,
                                        color = Color.White,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                        modifier = Modifier.weight(1f, fill = false)
                                    )
                                    val activeStream = currentPayload.streams.getOrNull(currentStreamIndex)
                                    val activeTag = activeStream?.effectiveAudioTag
                                    if (!activeTag.isNullOrBlank()) {
                                        val pillColor = if (activeStream.isSubtitled && !activeStream.isDubbed) {
                                            Color(0xFF38BDF8)
                                        } else {
                                            MaterialTheme.colorScheme.primary
                                        }
                                        Surface(
                                            color = pillColor.copy(alpha = 0.24f),
                                            shape = RoundedCornerShape(6.dp),
                                            border = BorderStroke(0.8.dp, pillColor.copy(alpha = 0.7f))
                                        ) {
                                            Text(
                                                text = activeTag,
                                                style = MaterialTheme.typography.labelSmall,
                                                color = pillColor,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 7.dp, vertical = 2.dp)
                                            )
                                        }
                                    }
                                }
                                if (!currentPayload.subtitle.isNullOrBlank()) {
                                    Text(
                                        text = currentPayload.subtitle,
                                        style = MaterialTheme.typography.bodySmall,
                                        color = Color.White.copy(alpha = 0.72f),
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis
                                    )
                                }
                            }
                        }

                        Row(verticalAlignment = Alignment.CenterVertically) {
                            // Sleep Timer button (shows orange tint when active)
                            IconButton(
                                onClick = { activeSheet = PlayerSheetType.SLEEP_TIMER },
                                modifier = Modifier.testTag("player_sleep_timer_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Bedtime,
                                    contentDescription = stringResource(R.string.player_sleep_timer),
                                    tint = if (sleepTimerMinutesLeft > 0 || sleepOnEpisodeEnd) {
                                        MaterialTheme.colorScheme.primary
                                    } else Color.White
                                )
                            }

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && activity != null) {
                                IconButton(
                                    onClick = {
                                        runCatching {
                                            val params = PictureInPictureParams.Builder()
                                                .setAspectRatio(Rational(16, 9))
                                                .build()
                                            activity.enterPictureInPictureMode(params)
                                        }
                                    },
                                    modifier = Modifier.testTag("player_pip_button")
                                ) {
                                    Icon(
                                        imageVector = Icons.Rounded.PictureInPictureAlt,
                                        contentDescription = stringResource(R.string.player_pip),
                                        tint = Color.White
                                    )
                                }
                            }

                            IconButton(
                                onClick = { cycleAspectRatio() },
                                modifier = Modifier.testTag("player_aspect_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.AspectRatio,
                                    contentDescription = aspectFitLabel,
                                    tint = Color.White
                                )
                            }

                            IconButton(
                                onClick = {
                                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                    isLocked = true
                                },
                                modifier = Modifier.testTag("player_lock_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Lock,
                                    contentDescription = stringResource(R.string.player_lock),
                                    tint = Color.White
                                )
                            }
                        }
                    }

                    // Center transport controls (LTR)
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        Row(
                            modifier = Modifier.align(Alignment.Center),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(36.dp)
                        ) {
                            IconButton(
                                onClick = {
                                    exoPlayer.seekTo((exoPlayer.currentPosition - 10_000L).coerceAtLeast(0L))
                                },
                                modifier = Modifier
                                    .size(54.dp)
                                    .testTag("player_rewind_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Replay10,
                                    contentDescription = stringResource(R.string.player_seek_backward),
                                    tint = Color.White,
                                    modifier = Modifier.size(34.dp)
                                )
                            }

                            Surface(
                                onClick = {
                                    if (exoPlayer.isPlaying) exoPlayer.pause() else exoPlayer.play()
                                },
                                color = MaterialTheme.colorScheme.primary,
                                shape = CircleShape,
                                modifier = Modifier
                                    .size(64.dp)
                                    .testTag("player_play_pause_button")
                            ) {
                                Box(contentAlignment = Alignment.Center) {
                                    Icon(
                                        imageVector = if (isPlaying) Icons.Rounded.Pause else Icons.Rounded.PlayArrow,
                                        contentDescription = stringResource(R.string.action_play),
                                        tint = MaterialTheme.colorScheme.onPrimary,
                                        modifier = Modifier.size(36.dp)
                                    )
                                }
                            }

                            IconButton(
                                onClick = {
                                    val target = exoPlayer.currentPosition + 10_000L
                                    exoPlayer.seekTo(if (durationMs > 0) target.coerceAtMost(durationMs) else target)
                                },
                                modifier = Modifier
                                    .size(54.dp)
                                    .testTag("player_forward_button")
                            ) {
                                Icon(
                                    imageVector = Icons.Rounded.Forward10,
                                    contentDescription = stringResource(R.string.player_seek_forward),
                                    tint = Color.White,
                                    modifier = Modifier.size(34.dp)
                                )
                            }
                        }
                    }

                    // Bottom Scrubber & Control Pills
                    Column(
                        modifier = Modifier
                            .align(Alignment.BottomCenter)
                            .fillMaxWidth(),
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                val displayedPos = if (isScrubbing) scrubPosMs else currentPosMs
                                Text(
                                    text = formatTimeMs(displayedPos),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = Color.White
                                )
                                Slider(
                                    value = if (durationMs > 0L) {
                                        (displayedPos.toFloat() / durationMs.toFloat()).coerceIn(0f, 1f)
                                    } else 0f,
                                    onValueChange = { fraction ->
                                        isScrubbing = true
                                        scrubPosMs = (fraction * durationMs).toLong()
                                    },
                                    onValueChangeFinished = {
                                        exoPlayer.seekTo(scrubPosMs)
                                        currentPosMs = scrubPosMs
                                        isScrubbing = false
                                    },
                                    colors = SliderDefaults.colors(
                                        thumbColor = MaterialTheme.colorScheme.primary,
                                        activeTrackColor = MaterialTheme.colorScheme.primary,
                                        inactiveTrackColor = Color.White.copy(alpha = 0.28f)
                                    ),
                                    modifier = Modifier
                                        .weight(1f)
                                        .testTag("player_seek_slider")
                                )
                                Text(
                                    text = formatTimeMs(durationMs),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = Color.White.copy(alpha = 0.78f)
                                )
                            }
                        }

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            PlayerControlPill(
                                icon = Icons.Rounded.Speed,
                                label = "${playbackSpeed}x",
                                onClick = { activeSheet = PlayerSheetType.SPEED },
                                testTag = "player_speed_button"
                            )

                            val qualityLabel = when {
                                currentPayload.streams.size > 1 -> currentPayload.streams[currentStreamIndex].label
                                selectedHlsHeight > 0 -> "${selectedHlsHeight}p"
                                else -> stringResource(R.string.player_quality)
                            }
                            PlayerControlPill(
                                icon = Icons.Rounded.HighQuality,
                                label = qualityLabel,
                                onClick = { activeSheet = PlayerSheetType.QUALITY },
                                testTag = "player_quality_button"
                            )

                            val activeAudioStream = currentPayload.streams.getOrNull(currentStreamIndex)
                            val audioPillLabel = when {
                                activeAudioStream?.isDubbed == true && activeAudioStream.isSubtitled -> "دوبله/زیرنویس"
                                activeAudioStream?.isDubbed == true -> stringResource(R.string.badge_dubbed)
                                activeAudioStream?.isSubtitled == true -> stringResource(R.string.badge_subtitled)
                                else -> stringResource(R.string.player_audio_track)
                            }
                            PlayerControlPill(
                                icon = Icons.Rounded.RecordVoiceOver,
                                label = audioPillLabel,
                                onClick = { activeSheet = PlayerSheetType.AUDIO },
                                testTag = "player_audio_button"
                            )

                            PlayerControlPill(
                                icon = Icons.Rounded.ClosedCaption,
                                label = stringResource(R.string.player_subtitle),
                                onClick = { activeSheet = PlayerSheetType.SUBTITLE },
                                testTag = "player_subtitle_button"
                            )

                            PlayerControlPill(
                                icon = Icons.Rounded.Subtitles,
                                label = stringResource(R.string.player_subtitle_style),
                                onClick = { activeSheet = PlayerSheetType.SUBTITLE_STYLE },
                                testTag = "player_subtitle_style_button"
                            )
                        }
                    }
                }
            }
        }

        // Skip Intro (+85s) Floating Button during opening minutes of series episodes
        val showSkipIntro = !inPipMode &&
            !isLocked &&
            !skipIntroDismissed &&
            !autoNextActive &&
            (!currentPayload.subtitle.isNullOrBlank() || currentPayload.nextEpisodes.isNotEmpty()) &&
            currentPosMs in 5_000L..150_000L &&
            (durationMs == 0L || durationMs > 180_000L)

        AnimatedVisibility(
            visible = showSkipIntro,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.BottomEnd)
                .padding(end = 24.dp, bottom = 94.dp)
        ) {
            SkipIntroFloatingButton(
                onClick = {
                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    skipIntroDismissed = true
                    val target = exoPlayer.currentPosition + 85_000L
                    exoPlayer.seekTo(if (durationMs > 0) target.coerceAtMost(durationMs) else target)
                    feedbackPillText = "+۸۵ ثانیه (رد تیتراژ)"
                }
            )
        }

        // Auto-Next Episode Countdown Card
        val nextEp = currentPayload.nextEpisodes.firstOrNull()
        AnimatedVisibility(
            visible = autoNextActive && nextEp != null && !inPipMode,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.BottomEnd)
                .padding(end = 24.dp, bottom = 78.dp)
        ) {
            if (nextEp != null) {
                AutoNextEpisodeCard(
                    nextEpisode = nextEp,
                    countdownSec = autoNextCountdown,
                    onPlayNext = { advanceToNextEpisode() },
                    onCancel = {
                        autoNextActive = false
                        autoNextDismissed = true
                    }
                )
            }
        }

        // Settings Selection Dialog Overlay
        if (activeSheet != PlayerSheetType.NONE && !inPipMode) {
            PlayerDialogScrim(onDismiss = { activeSheet = PlayerSheetType.NONE }) {
                when (activeSheet) {
                    PlayerSheetType.SPEED -> {
                        Text(
                            text = stringResource(R.string.player_speed),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Spacer(Modifier.height(4.dp))
                        listOf(0.5f, 0.75f, 1.0f, 1.25f, 1.5f, 1.75f, 2.0f).forEach { speed ->
                            PlayerOptionRow(
                                label = if (speed == 1.0f) "عادی (1.0x)" else "${speed}x",
                                selected = playbackSpeed == speed,
                                onClick = {
                                    playbackSpeed = speed
                                    exoPlayer.playbackParameters = PlaybackParameters(speed)
                                    activeSheet = PlayerSheetType.NONE
                                }
                            )
                        }
                    }

                    PlayerSheetType.QUALITY -> {
                        Text(
                            text = stringResource(R.string.player_quality),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Spacer(Modifier.height(4.dp))
                        if (currentPayload.streams.size > 1) {
                            val indexed = currentPayload.streams.mapIndexed { idx, s -> idx to s }
                            val dubGroup = indexed.filter { it.second.isDubbed }
                            val subGroup = indexed.filter { it.second.isSubtitled && !it.second.isDubbed }
                            val otherGroup = indexed.filter { !it.second.isDubbed && !it.second.isSubtitled }
                            val hasGroups = dubGroup.isNotEmpty() && subGroup.isNotEmpty()

                            if (hasGroups) {
                                Text(
                                    text = stringResource(R.string.detail_version_dubbed_header),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = MaterialTheme.colorScheme.primary,
                                    fontWeight = FontWeight.Bold
                                )
                                dubGroup.forEach { (idx, stream) ->
                                    val fullLabel = listOfNotNull(stream.label, stream.effectiveAudioTag).joinToString(" • ")
                                    PlayerOptionRow(
                                        label = fullLabel,
                                        selected = idx == currentStreamIndex,
                                        onClick = {
                                            currentStreamIndex = idx
                                            selectedHlsHeight = -1
                                            feedbackPillText = fullLabel
                                            activeSheet = PlayerSheetType.NONE
                                        }
                                    )
                                }
                                Spacer(Modifier.height(4.dp))
                                Text(
                                    text = stringResource(R.string.detail_version_subtitled_header),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = Color(0xFF38BDF8),
                                    fontWeight = FontWeight.Bold
                                )
                                subGroup.forEach { (idx, stream) ->
                                    val fullLabel = listOfNotNull(stream.label, stream.effectiveAudioTag).joinToString(" • ")
                                    PlayerOptionRow(
                                        label = fullLabel,
                                        selected = idx == currentStreamIndex,
                                        onClick = {
                                            currentStreamIndex = idx
                                            selectedHlsHeight = -1
                                            feedbackPillText = fullLabel
                                            activeSheet = PlayerSheetType.NONE
                                        }
                                    )
                                }
                                if (otherGroup.isNotEmpty()) {
                                    Spacer(Modifier.height(4.dp))
                                    Text(
                                        text = stringResource(R.string.detail_version_other_header),
                                        style = MaterialTheme.typography.labelMedium,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        fontWeight = FontWeight.Bold
                                    )
                                    otherGroup.forEach { (idx, stream) ->
                                        PlayerOptionRow(
                                            label = stream.label,
                                            selected = idx == currentStreamIndex,
                                            onClick = {
                                                currentStreamIndex = idx
                                                selectedHlsHeight = -1
                                                feedbackPillText = stream.label
                                                activeSheet = PlayerSheetType.NONE
                                            }
                                        )
                                    }
                                }
                            } else {
                                currentPayload.streams.forEachIndexed { idx, stream ->
                                    val fullLabel = listOfNotNull(stream.label, stream.effectiveAudioTag).joinToString(" • ")
                                    PlayerOptionRow(
                                        label = fullLabel,
                                        selected = idx == currentStreamIndex,
                                        onClick = {
                                            currentStreamIndex = idx
                                            selectedHlsHeight = -1
                                            feedbackPillText = fullLabel
                                            activeSheet = PlayerSheetType.NONE
                                        }
                                    )
                                }
                            }
                        } else {
                            PlayerOptionRow(
                                label = stringResource(R.string.player_quality_auto),
                                selected = selectedHlsHeight == -1,
                                onClick = {
                                    applyHlsQuality(null)
                                    activeSheet = PlayerSheetType.NONE
                                }
                            )
                            hlsQualities.forEach { option ->
                                PlayerOptionRow(
                                    label = option.label,
                                    selected = selectedHlsHeight == option.height,
                                    onClick = {
                                        applyHlsQuality(option)
                                        activeSheet = PlayerSheetType.NONE
                                    }
                                )
                            }
                        }
                    }

                    PlayerSheetType.SUBTITLE -> {
                        Text(
                            text = stringResource(R.string.player_subtitle),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Spacer(Modifier.height(4.dp))
                        PlayerOptionRow(
                            label = stringResource(R.string.player_subtitle_off),
                            selected = selectedSubtitleIndex < 0,
                            onClick = {
                                applySubtitleSelection(-1)
                                activeSheet = PlayerSheetType.NONE
                            }
                        )
                        val textGroups = exoPlayer.currentTracks.groups.filter { it.type == C.TRACK_TYPE_TEXT }
                        textGroups.forEachIndexed { idx, group ->
                            val format = group.getTrackFormat(0)
                            val label = format.label
                                ?: currentPayload.subtitles.getOrNull(idx)?.label
                                ?: format.language
                                ?: "زیرنویس ${idx + 1}"
                            PlayerOptionRow(
                                label = label,
                                selected = selectedSubtitleIndex == idx,
                                onClick = {
                                    applySubtitleSelection(idx)
                                    activeSheet = PlayerSheetType.NONE
                                }
                            )
                        }
                    }

                    PlayerSheetType.AUDIO -> {
                        Text(
                            text = stringResource(R.string.player_audio_track),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Spacer(Modifier.height(4.dp))

                        val versionStreams = currentPayload.streams.mapIndexed { idx, s -> idx to s }
                            .filter { it.second.isDubbed || it.second.isSubtitled }
                        if (currentPayload.streams.size > 1 && versionStreams.isNotEmpty()) {
                            Text(
                                text = stringResource(R.string.player_switch_version_title),
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.primary,
                                fontWeight = FontWeight.Bold
                            )
                            currentPayload.streams.forEachIndexed { idx, stream ->
                                val rowLabel = listOfNotNull(stream.effectiveAudioTag, stream.label).joinToString(" • ")
                                PlayerOptionRow(
                                    label = rowLabel,
                                    selected = idx == currentStreamIndex,
                                    onClick = {
                                        currentStreamIndex = idx
                                        selectedHlsHeight = -1
                                        feedbackPillText = stream.effectiveAudioTag ?: stream.label
                                        activeSheet = PlayerSheetType.NONE
                                    }
                                )
                            }
                            if (audioTracks.isNotEmpty()) {
                                Spacer(Modifier.height(6.dp))
                                Text(
                                    text = stringResource(R.string.player_embedded_audio_title),
                                    style = MaterialTheme.typography.labelMedium,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                        }

                        if (audioTracks.isNotEmpty() || versionStreams.isEmpty()) {
                            PlayerOptionRow(
                                label = stringResource(R.string.player_audio_default),
                                selected = selectedAudioIndex < 0,
                                onClick = {
                                    applyAudioSelection(-1)
                                    activeSheet = PlayerSheetType.NONE
                                }
                            )
                            audioTracks.forEachIndexed { idx, track ->
                                PlayerOptionRow(
                                    label = track.label,
                                    selected = selectedAudioIndex == idx,
                                    onClick = {
                                        applyAudioSelection(idx)
                                        activeSheet = PlayerSheetType.NONE
                                    }
                                )
                            }
                        }
                    }

                    PlayerSheetType.SLEEP_TIMER -> {
                        Text(
                            text = stringResource(R.string.player_sleep_timer),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Spacer(Modifier.height(4.dp))
                        PlayerOptionRow(
                            label = stringResource(R.string.player_sleep_off),
                            selected = sleepTimerMinutesLeft == 0 && !sleepOnEpisodeEnd,
                            onClick = {
                                sleepTimerMinutesLeft = 0
                                sleepOnEpisodeEnd = false
                                activeSheet = PlayerSheetType.NONE
                            }
                        )
                        listOf(15, 30, 45, 60).forEach { mins ->
                            PlayerOptionRow(
                                label = "$mins دقیقه دیگر",
                                selected = sleepTimerMinutesLeft == mins && !sleepOnEpisodeEnd,
                                onClick = {
                                    sleepOnEpisodeEnd = false
                                    sleepTimerMinutesLeft = mins
                                    feedbackPillText = "تایمر خواب: $mins دقیقه"
                                    activeSheet = PlayerSheetType.NONE
                                }
                            )
                        }
                        PlayerOptionRow(
                            label = stringResource(R.string.player_sleep_end_episode),
                            selected = sleepOnEpisodeEnd,
                            onClick = {
                                sleepTimerMinutesLeft = 0
                                sleepOnEpisodeEnd = true
                                feedbackPillText = "توقف در پایان این قسمت"
                                activeSheet = PlayerSheetType.NONE
                            }
                        )
                    }

                    PlayerSheetType.SUBTITLE_STYLE -> {
                        SubtitleStyleDialogContent(
                            preferences = preferences,
                            onUpdate = onUpdatePreferences
                        )
                    }

                    PlayerSheetType.NONE -> Unit
                }
            }
        }
    }
}

private fun formatTimeMs(ms: Long): String {
    val totalSec = (ms.coerceAtLeast(0L)) / 1000L
    val hours = totalSec / 3600L
    val minutes = (totalSec % 3600L) / 60L
    val seconds = totalSec % 60L
    return if (hours > 0L) {
        String.format("%02d:%02d:%02d", hours, minutes, seconds)
    } else {
        String.format("%02d:%02d", minutes, seconds)
    }
}

private tailrec fun Context.findActivity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.findActivity()
    else -> null
}
