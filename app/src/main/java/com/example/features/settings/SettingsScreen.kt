package com.example.features.settings

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.ChildCare
import androidx.compose.material.icons.rounded.CleaningServices
import androidx.compose.material.icons.rounded.HighQuality
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Notifications
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Subtitles
import androidx.compose.material.icons.rounded.Wifi
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import coil.Coil
import coil.annotation.ExperimentalCoilApi
import com.example.BuildConfig
import com.example.R
import com.example.data.model.AppPreferences
import com.example.data.auth.AuthRepository
import com.example.data.model.SubtitleBgPreset
import com.example.data.model.SubtitleColorPreset
import com.example.data.sync.SyncRepository
import com.example.ui.components.CardShape
import com.example.ui.components.ParentalPinDialog
import com.example.ui.components.rememberSecretTapTrigger
import com.example.ui.theme.ObsidianBlack
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.util.Locale

@OptIn(ExperimentalLayoutApi::class, ExperimentalCoilApi::class)
@Composable
fun SettingsScreen(
    preferences: AppPreferences,
    onUpdatePreferences: ((AppPreferences) -> AppPreferences) -> Unit,
    onToggleKidsMode: () -> Unit,
    onClearApiCache: suspend () -> Unit,
    onOpenDebug: () -> Unit,
    onBack: () -> Unit,
    authRepository: AuthRepository,
    syncRepository: SyncRepository,
    onAuthChanged: () -> Unit,
    authVersion: Int = 0
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }
    val secretTap = rememberSecretTapTrigger(onTriggered = onOpenDebug)
    val notificationPermissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { }
    var cacheSizeBytes by remember { mutableLongStateOf(0L) }
    var showChangePinDialog by remember { mutableStateOf(false) }
    var accountEmail by remember { mutableStateOf(authRepository.email().orEmpty()) }
    var accountPassword by remember { mutableStateOf("") }
    var accountName by remember { mutableStateOf(authRepository.name().orEmpty()) }
    var accountBusy by remember { mutableStateOf(false) }
    var accountMessage by remember { mutableStateOf<String?>(null) }
    val isLoggedIn = remember(authVersion) { authRepository.isLoggedIn() }
    val authEmail = remember(authVersion) { authRepository.email().orEmpty() }
    val authName = remember(authVersion) { authRepository.name().orEmpty() }
    val cacheClearedMsg = stringResource(R.string.settings_cache_cleared)
    val pinSavedMsg = stringResource(R.string.kids_pin_saved)

    LaunchedEffect(Unit) {
        cacheSizeBytes = withContext(Dispatchers.IO) { computeCacheSizeBytes(context) }
    }

    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) }
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .safeDrawingPadding()
        ) {
            // Top bar
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 8.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                IconButton(
                    onClick = onBack,
                    modifier = Modifier.testTag("settings_back_button")
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.ArrowBack,
                        contentDescription = stringResource(R.string.action_back),
                        tint = MaterialTheme.colorScheme.onBackground
                    )
                }
                Text(
                    text = stringResource(R.string.settings_title),
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.onBackground,
                    fontWeight = FontWeight.Bold
                )
            }

            Column(
                modifier = Modifier
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                // 0. Account & Sync
                SettingsSectionCard(
                    icon = Icons.Rounded.Person,
                    title = "حساب کاربری و همگام‌سازی"
                ) {
                    if (isLoggedIn) {
                        Text(
                            text = "وارد شده: $authEmail",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Button(
                                onClick = {
                                    scope.launch {
                                        authRepository.logout()
                                        accountMessage = "خروج انجام شد."
                                        onAuthChanged()
                                    }
                                },
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = MaterialTheme.colorScheme.surfaceVariant,
                                    contentColor = MaterialTheme.colorScheme.onSurface
                                )
                            ) {
                                Text("خروج")
                            }
                            Button(
                                onClick = {
                                    scope.launch {
                                        accountBusy = true
                                        val result = syncRepository.pushAll()
                                        accountBusy = false
                                        accountMessage = result.fold(
                                            { "همگام‌سازی انجام شد ($it مورد)." },
                                            { "خطا: ${it.message}" }
                                        )
                                    }
                                },
                                enabled = !accountBusy
                            ) {
                                Text(if (accountBusy) "در حال..." else "همگام‌سازی")
                            }
                        }
                    } else {
                        OutlinedTextField(
                            value = accountName.ifBlank { authName },
                            onValueChange = { accountName = it },
                            label = { Text("نام") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        OutlinedTextField(
                            value = accountEmail,
                            onValueChange = { accountEmail = it },
                            label = { Text("ایمیل") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        OutlinedTextField(
                            value = accountPassword,
                            onValueChange = { accountPassword = it },
                            label = { Text("رمز عبور") },
                            singleLine = true,
                            visualTransformation = PasswordVisualTransformation(),
                            modifier = Modifier.fillMaxWidth()
                        )
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Button(
                                onClick = {
                                    scope.launch {
                                        accountBusy = true
                                        val result = authRepository.login(accountEmail, accountPassword)
                                        accountBusy = false
                                        accountMessage = result.fold(
                                            { "ورود موفق: ${it.name}" },
                                            { "خطا: ${it.message}" }
                                        )
                                        if (result.isSuccess) onAuthChanged()
                                    }
                                },
                                enabled = !accountBusy
                            ) {
                                Text(if (accountBusy) "..." else "ورود")
                            }
                            OutlinedButton(
                                onClick = {
                                    scope.launch {
                                        accountBusy = true
                                        val result = authRepository.register(accountName, accountEmail, accountPassword)
                                        accountBusy = false
                                        accountMessage = result.fold(
                                            { "ثبت‌نام موفق: ${it.name}" },
                                            { "خطا: ${it.message}" }
                                        )
                                        if (result.isSuccess) onAuthChanged()
                                    }
                                },
                                enabled = !accountBusy
                            ) {
                                Text("ثبت‌نام")
                            }
                        }
                    }
                    accountMessage?.let { msg ->
                        Text(
                            text = msg,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.primary
                        )
                    }
                }

                // 1. Playback & Quality
                SettingsSectionCard(
                    icon = Icons.Rounded.HighQuality,
                    title = stringResource(R.string.settings_playback_section)
                ) {
                    Text(
                        text = stringResource(R.string.settings_default_quality),
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        val qualities = listOf(
                            "AUTO" to stringResource(R.string.player_quality_auto),
                            "1080p" to "1080p",
                            "720p" to "720p",
                            "480p" to "480p"
                        )
                        qualities.forEach { (key, label) ->
                            SettingsChoicePill(
                                label = label,
                                selected = preferences.defaultQuality == key,
                                onClick = {
                                    onUpdatePreferences { it.copy(defaultQuality = key) }
                                },
                                testTag = "settings_quality_${key.lowercase()}"
                            )
                        }
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)

                    SettingsToggleRow(
                        title = stringResource(R.string.settings_auto_next),
                        subtitle = stringResource(R.string.settings_auto_next_desc),
                        checked = preferences.autoNextEpisode,
                        onCheckedChange = { enabled ->
                            onUpdatePreferences { it.copy(autoNextEpisode = enabled) }
                        },
                        testTag = "settings_auto_next_switch"
                    )
                }

                // 2. Downloads & Network
                SettingsSectionCard(
                    icon = Icons.Rounded.Wifi,
                    title = stringResource(R.string.settings_downloads_section)
                ) {
                    SettingsToggleRow(
                        title = stringResource(R.string.settings_wifi_only),
                        subtitle = stringResource(R.string.settings_wifi_only_desc),
                        checked = preferences.wifiOnlyDownloads,
                        onCheckedChange = { enabled ->
                            onUpdatePreferences { it.copy(wifiOnlyDownloads = enabled) }
                        },
                        testTag = "settings_wifi_only_switch"
                    )
                }

                // 2.5 New Episode Notifications
                SettingsSectionCard(
                    icon = Icons.Rounded.Notifications,
                    title = stringResource(R.string.settings_notifications_section)
                ) {
                    SettingsToggleRow(
                        title = stringResource(R.string.settings_new_episodes_notifications),
                        subtitle = stringResource(R.string.settings_new_episodes_notifications_desc),
                        checked = preferences.newEpisodesNotifications,
                        onCheckedChange = { enabled ->
                            onUpdatePreferences { it.copy(newEpisodesNotifications = enabled) }
                            if (enabled &&
                                Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                                ContextCompat.checkSelfPermission(
                                    context,
                                    Manifest.permission.POST_NOTIFICATIONS
                                ) != PackageManager.PERMISSION_GRANTED
                            ) {
                                notificationPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
                            }
                        },
                        testTag = "settings_new_episodes_switch"
                    )
                }

                // 2.6 Kids Mode & Parental PIN
                SettingsSectionCard(
                    icon = Icons.Rounded.ChildCare,
                    title = stringResource(R.string.kids_mode_title)
                ) {
                    SettingsToggleRow(
                        title = stringResource(R.string.kids_mode_title),
                        subtitle = stringResource(R.string.kids_mode_desc),
                        checked = preferences.kidsModeEnabled,
                        onCheckedChange = { onToggleKidsMode() },
                        testTag = "settings_kids_mode_switch"
                    )
                    HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant)
                    OutlinedButton(
                        onClick = { showChangePinDialog = true },
                        shape = CardShape,
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(46.dp)
                            .testTag("settings_change_pin_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Lock,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(Modifier.width(8.dp))
                        Text(
                            text = stringResource(R.string.kids_pin_change_title),
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                }

                // 2.7 TV / 10-foot UI mode
                SettingsSectionCard(
                    icon = Icons.Rounded.Info,
                    title = "حالت تلویزیون (TV)"
                ) {
                    SettingsToggleRow(
                        title = "فعال‌سازی رابط ۱۰ فوتی",
                        subtitle = "فوکوس و حاشیه‌های D-pad را روی هر دستگاهی فعال می‌کند",
                        checked = preferences.forceTvMode,
                        onCheckedChange = { enabled ->
                            onUpdatePreferences { it.copy(forceTvMode = enabled) }
                        },
                        testTag = "settings_force_tv_mode_switch"
                    )
                }

                // 3. Persian Subtitle Styling
                SettingsSectionCard(
                    icon = Icons.Rounded.Subtitles,
                    title = stringResource(R.string.settings_subtitle_section)
                ) {
                    // Live preview box
                    val previewTextColor = when (preferences.subtitleColor) {
                        SubtitleColorPreset.WHITE -> Color.White
                        SubtitleColorPreset.YELLOW -> Color(0xFFFFD54F)
                        SubtitleColorPreset.ORANGE -> Color(0xFFFF9A3C)
                    }
                    val previewBgColor = when (preferences.subtitleBg) {
                        SubtitleBgPreset.TRANSPARENT -> Color.Transparent
                        SubtitleBgPreset.SEMI_DARK -> Color(0xAA000000)
                        SubtitleBgPreset.SOLID_DARK -> Color(0xFF000000)
                    }

                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(84.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(ObsidianBlack)
                            .border(1.dp, MaterialTheme.colorScheme.outlineVariant, RoundedCornerShape(12.dp)),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = "این یک نمونه زیرنویس فارسی فیلم‌کیس است",
                            color = previewTextColor,
                            fontSize = preferences.subtitleSizeSp.sp,
                            textAlign = TextAlign.Center,
                            style = MaterialTheme.typography.bodyLarge,
                            modifier = Modifier
                                .clip(RoundedCornerShape(6.dp))
                                .background(previewBgColor)
                                .padding(horizontal = 12.dp, vertical = 4.dp)
                        )
                    }

                    Text(
                        text = stringResource(R.string.settings_subtitle_size),
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(16f to "کوچک", 20f to "متوسط", 24f to "بزرگ", 28f to "خیلی بزرگ")
                            .forEach { (sp, label) ->
                                SettingsChoicePill(
                                    label = label,
                                    selected = preferences.subtitleSizeSp == sp,
                                    onClick = {
                                        onUpdatePreferences { it.copy(subtitleSizeSp = sp) }
                                    },
                                    testTag = "settings_sub_size_${sp.toInt()}"
                                )
                            }
                    }

                    Text(
                        text = stringResource(R.string.settings_subtitle_color),
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(
                            SubtitleColorPreset.WHITE to "سفید",
                            SubtitleColorPreset.YELLOW to "زرد سینمایی",
                            SubtitleColorPreset.ORANGE to "نارنجی"
                        ).forEach { (preset, label) ->
                            SettingsChoicePill(
                                label = label,
                                selected = preferences.subtitleColor == preset,
                                onClick = {
                                    onUpdatePreferences { it.copy(subtitleColor = preset) }
                                },
                                testTag = "settings_sub_color_${preset.name.lowercase()}"
                            )
                        }
                    }

                    Text(
                        text = stringResource(R.string.settings_subtitle_bg),
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(
                            SubtitleBgPreset.TRANSPARENT to "شفاف",
                            SubtitleBgPreset.SEMI_DARK to "نیمه‌تیره",
                            SubtitleBgPreset.SOLID_DARK to "مشکی"
                        ).forEach { (preset, label) ->
                            SettingsChoicePill(
                                label = label,
                                selected = preferences.subtitleBg == preset,
                                onClick = {
                                    onUpdatePreferences { it.copy(subtitleBg = preset) }
                                },
                                testTag = "settings_sub_bg_${preset.name.lowercase()}"
                            )
                        }
                    }
                }

                // 4. Storage & Cache
                SettingsSectionCard(
                    icon = Icons.Rounded.CleaningServices,
                    title = stringResource(R.string.settings_storage_section)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "حجم فعلی کش تصاویر و API",
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Text(
                            text = formatCacheSize(cacheSizeBytes),
                            style = MaterialTheme.typography.titleSmall,
                            color = MaterialTheme.colorScheme.primary,
                            fontWeight = FontWeight.Bold
                        )
                    }

                    Button(
                        onClick = {
                            scope.launch {
                                withContext(Dispatchers.IO) {
                                    runCatching {
                                        val loader = Coil.imageLoader(context)
                                        loader.memoryCache?.clear()
                                        loader.diskCache?.clear()
                                    }
                                    onClearApiCache()
                                }
                                cacheSizeBytes = withContext(Dispatchers.IO) {
                                    computeCacheSizeBytes(context)
                                }
                                snackbarHostState.showSnackbar(cacheClearedMsg)
                            }
                        },
                        shape = CardShape,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = MaterialTheme.colorScheme.primaryContainer,
                            contentColor = MaterialTheme.colorScheme.primary
                        ),
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(48.dp)
                            .testTag("settings_clear_cache_button")
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.CleaningServices,
                            contentDescription = null,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(Modifier.width(8.dp))
                        Text(
                            text = stringResource(R.string.settings_clear_cache),
                            style = MaterialTheme.typography.labelLarge,
                            fontWeight = FontWeight.Bold
                        )
                    }
                }

                // 5. App Version (5 taps opens Debug JSON Inspector)
                Surface(
                    color = MaterialTheme.colorScheme.surface,
                    shape = CardShape,
                    border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(CardShape)
                        .clickable { secretTap() }
                        .testTag("settings_version_card")
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(16.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Info,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(20.dp)
                            )
                            Text(
                                text = stringResource(R.string.settings_version_label),
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                        Text(
                            text = "v${BuildConfig.VERSION_NAME}",
                            style = MaterialTheme.typography.labelLarge,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }

                Spacer(Modifier.height(24.dp))
            }
        }
    }

    if (showChangePinDialog) {
        ParentalPinDialog(
            title = stringResource(R.string.kids_pin_change_title),
            subtitle = "رمز ۴ رقمی جدید والدین را وارد کنید",
            expectedPin = null,
            onSuccess = { newPin ->
                showChangePinDialog = false
                onUpdatePreferences { it.copy(parentalPin = newPin) }
                scope.launch { snackbarHostState.showSnackbar(pinSavedMsg) }
            },
            onDismiss = { showChangePinDialog = false }
        )
    }
}

@Composable
private fun SettingsSectionCard(
    icon: ImageVector,
    title: String,
    content: @Composable () -> Unit
) {
    Surface(
        color = MaterialTheme.colorScheme.surface,
        shape = CardShape,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(20.dp)
                )
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurface,
                    fontWeight = FontWeight.Bold
                )
            }
            content()
        }
    }
}

@Composable
private fun SettingsToggleRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    testTag: String
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(
            modifier = Modifier
                .weight(1f)
                .padding(end = 12.dp),
            verticalArrangement = Arrangement.spacedBy(2.dp)
        ) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurface
            )
            Text(
                text = subtitle,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            colors = SwitchDefaults.colors(
                checkedThumbColor = MaterialTheme.colorScheme.onPrimary,
                checkedTrackColor = MaterialTheme.colorScheme.primary
            ),
            modifier = Modifier.testTag(testTag)
        )
    }
}

@Composable
private fun SettingsChoicePill(
    label: String,
    selected: Boolean,
    onClick: () -> Unit,
    testTag: String
) {
    Surface(
        onClick = onClick,
        shape = RoundedCornerShape(10.dp),
        color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.background,
        border = if (selected) null else BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
        modifier = Modifier
            .height(38.dp)
            .testTag(testTag)
    ) {
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.padding(horizontal = 12.dp)
        ) {
            Text(
                text = label,
                style = MaterialTheme.typography.labelMedium,
                color = if (selected) MaterialTheme.colorScheme.onPrimary
                else MaterialTheme.colorScheme.onSurface,
                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium
            )
        }
    }
}

private fun computeCacheSizeBytes(context: Context): Long {
    fun dirSize(file: File?): Long {
        if (file == null || !file.exists()) return 0L
        if (file.isFile) return file.length()
        return file.listFiles()?.sumOf { dirSize(it) } ?: 0L
    }
    return dirSize(context.cacheDir) + dirSize(context.externalCacheDir)
}

private fun formatCacheSize(bytes: Long): String {
    if (bytes < 1024L) return "$bytes B"
    val kb = bytes / 1024.0
    if (kb < 1024.0) return String.format(Locale.US, "%.1f KB", kb)
    val mb = kb / 1024.0
    return String.format(Locale.US, "%.1f MB", mb)
}
