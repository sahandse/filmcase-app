package com.example.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.example.R

val VazirmatnFontFamily = FontFamily(
    Font(R.font.vazirmatn, FontWeight.Normal)
)

val FilmCaseTypography = Typography(
    displaySmall = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 30.sp,
        lineHeight = 40.sp,
        letterSpacing = (-0.2).sp
    ),
    headlineMedium = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 24.sp,
        lineHeight = 34.sp,
        letterSpacing = (-0.1).sp
    ),
    headlineSmall = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 20.sp,
        lineHeight = 30.sp,
        letterSpacing = 0.sp
    ),
    titleLarge = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Bold,
        fontSize = 18.sp,
        lineHeight = 26.sp,
        letterSpacing = 0.sp
    ),
    titleMedium = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 16.sp,
        lineHeight = 24.sp,
        letterSpacing = 0.1.sp
    ),
    titleSmall = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Medium,
        fontSize = 14.sp,
        lineHeight = 21.sp,
        letterSpacing = 0.1.sp
    ),
    bodyLarge = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 15.sp,
        lineHeight = 24.sp,
        letterSpacing = 0.1.sp
    ),
    bodyMedium = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 13.sp,
        lineHeight = 21.sp,
        letterSpacing = 0.1.sp
    ),
    bodySmall = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Normal,
        fontSize = 12.sp,
        lineHeight = 19.sp,
        letterSpacing = 0.1.sp
    ),
    labelLarge = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.SemiBold,
        fontSize = 14.sp,
        lineHeight = 20.sp,
        letterSpacing = 0.2.sp
    ),
    labelMedium = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Medium,
        fontSize = 12.sp,
        lineHeight = 17.sp,
        letterSpacing = 0.2.sp
    ),
    labelSmall = TextStyle(
        fontFamily = VazirmatnFontFamily,
        fontWeight = FontWeight.Medium,
        fontSize = 11.sp,
        lineHeight = 15.sp,
        letterSpacing = 0.2.sp
    )
)

// Scaled-up typography for 10-foot TV UI (~1.2x)
val FilmCaseTvTypography = Typography(
    displaySmall = FilmCaseTypography.displaySmall.copy(fontSize = 36.sp, lineHeight = 48.sp),
    headlineMedium = FilmCaseTypography.headlineMedium.copy(fontSize = 29.sp, lineHeight = 40.sp),
    headlineSmall = FilmCaseTypography.headlineSmall.copy(fontSize = 24.sp, lineHeight = 34.sp),
    titleLarge = FilmCaseTypography.titleLarge.copy(fontSize = 22.sp, lineHeight = 32.sp),
    titleMedium = FilmCaseTypography.titleMedium.copy(fontSize = 19.sp, lineHeight = 28.sp),
    titleSmall = FilmCaseTypography.titleSmall.copy(fontSize = 17.sp, lineHeight = 24.sp),
    bodyLarge = FilmCaseTypography.bodyLarge.copy(fontSize = 18.sp, lineHeight = 28.sp),
    bodyMedium = FilmCaseTypography.bodyMedium.copy(fontSize = 16.sp, lineHeight = 24.sp),
    bodySmall = FilmCaseTypography.bodySmall.copy(fontSize = 14.sp, lineHeight = 20.sp),
    labelLarge = FilmCaseTypography.labelLarge.copy(fontSize = 17.sp, lineHeight = 24.sp),
    labelMedium = FilmCaseTypography.labelMedium.copy(fontSize = 14.sp, lineHeight = 18.sp),
    labelSmall = FilmCaseTypography.labelSmall.copy(fontSize = 13.sp, lineHeight = 16.sp)
)
