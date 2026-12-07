package com.example.ui.theme

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import android.content.pm.PackageManager
import com.example.BuildConfig
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp

private val FilmCaseDarkColorScheme = darkColorScheme(
    primary = FilmCaseOrange,
    onPrimary = OnFilmCaseOrange,
    primaryContainer = FilmCaseOrangeContainer,
    onPrimaryContainer = OnFilmCaseOrangeContainer,
    secondary = FilmCaseOrangePressed,
    onSecondary = OnFilmCaseOrange,
    secondaryContainer = SurfaceElevated,
    onSecondaryContainer = TextPrimary,
    tertiary = RatingGold,
    onTertiary = ObsidianBlack,
    background = ObsidianBlack,
    onBackground = TextPrimary,
    surface = SurfaceDark,
    onSurface = TextPrimary,
    surfaceVariant = SurfaceElevated,
    onSurfaceVariant = TextSecondary,
    surfaceContainerLowest = SurfaceLowest,
    surfaceContainerLow = SurfaceDark,
    surfaceContainer = SurfaceDark,
    surfaceContainerHigh = SurfaceElevated,
    surfaceContainerHighest = SurfaceElevated,
    outline = HairlineBorder,
    outlineVariant = HairlineBorder,
    error = ErrorCrimson,
    onError = ObsidianBlack,
    errorContainer = ErrorContainerDark,
    onErrorContainer = TextPrimary
)

val FilmCaseShapes = Shapes(
    small = RoundedCornerShape(10.dp),
    medium = RoundedCornerShape(14.dp),
    large = RoundedCornerShape(14.dp),
    extraLarge = RoundedCornerShape(20.dp)
)

@Composable
fun FilmCaseTheme(
    content: @Composable () -> Unit
) {
    val context = LocalContext.current
    val isTv = remember { BuildConfig.IS_TV_BUILD || context.packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) }
    val typography = if (isTv) FilmCaseTvTypography else FilmCaseTypography
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
        MaterialTheme(
            colorScheme = FilmCaseDarkColorScheme,
            typography = typography,
            shapes = FilmCaseShapes,
            content = content
        )
    }
}
