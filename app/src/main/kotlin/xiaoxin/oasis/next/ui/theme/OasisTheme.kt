package xiaoxin.oasis.next.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import top.yukonga.miuix.kmp.theme.MiuixTheme
import top.yukonga.miuix.kmp.theme.darkColorScheme
import top.yukonga.miuix.kmp.theme.lightColorScheme
import xiaoxin.oasis.next.data.model.ThemeConfig

val LocalThemeConfig = staticCompositionLocalOf { ThemeConfig() }
val LocalAccentColor = staticCompositionLocalOf { Color(0xFF0284C7) }
val LocalIsDarkTheme = staticCompositionLocalOf { false }

@Composable
fun OasisTheme(
    config: ThemeConfig,
    content: @Composable () -> Unit,
) {
    val systemDark = isSystemInDarkTheme()
    val isDark = when (config.mode) {
        "light" -> false
        "dark" -> true
        else -> systemDark
    }
    val accent = Color(config.seedColor)
    val colorScheme = if (isDark) {
        darkColorScheme(
            primary = accent,
            background = if (config.amoledDark) Color.Black else Color(0xFF0F1115),
            surface = if (config.amoledDark) Color(0xFF0A0A0A) else Color(0xFF181C22),
            surfaceContainer = if (config.amoledDark) Color(0xFF111111) else Color(0xFF1E232B),
        )
    } else {
        lightColorScheme(
            primary = accent,
            background = Color(0xFFF3F4F6),
            surface = Color.White,
            surfaceContainer = Color.White,
        )
    }

    CompositionLocalProvider(
        LocalThemeConfig provides config,
        LocalAccentColor provides accent,
        LocalIsDarkTheme provides isDark,
    ) {
        MiuixTheme(colors = colorScheme) {
            content()
        }
    }
}
