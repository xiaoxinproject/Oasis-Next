package xiaoxin.oasis.next.ui.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Air
import androidx.compose.material.icons.rounded.DevicesOther
import androidx.compose.material.icons.rounded.LocalLaundryService
import androidx.compose.material.icons.rounded.Shower
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.border
import top.yukonga.miuix.kmp.basic.Text
import xiaoxin.oasis.next.ui.theme.LocalAccentColor
import xiaoxin.oasis.next.ui.theme.LocalIsDarkTheme
import xiaoxin.oasis.next.ui.theme.LocalThemeConfig

enum class DeviceCategory(val label: String, val icon: ImageVector, val defaultMinutes: Int) {
    DRINKING("饮水", Icons.Rounded.WaterDrop, 5),
    SHOWER("淋浴", Icons.Rounded.Shower, 15),
    LAUNDRY("洗衣", Icons.Rounded.LocalLaundryService, 35),
    DRYER("吹风", Icons.Rounded.Air, 5),
    OTHER("设备", Icons.Rounded.DevicesOther, 15),
}

object DeviceCategoryHelper {
    fun detect(name: String, location: String = ""): DeviceCategory {
        val text = "$name $location".lowercase()
        return when {
            listOf("洗衣", "洗烘", "滚筒", "波轮", "烘干", "wash", "laundry").any { text.contains(it) } -> DeviceCategory.LAUNDRY
            listOf("吹风", "电吹", "干发", "dryer", "hair").any { text.contains(it) } -> DeviceCategory.DRYER
            listOf("淋浴", "洗澡", "沐浴", "浴室", "热水器", "shower").any { text.contains(it) } -> DeviceCategory.SHOWER
            listOf("饮水", "直饮", "开水", "水机", "喝水", "纯水", "water").any { text.contains(it) } -> DeviceCategory.DRINKING
            else -> DeviceCategory.OTHER
        }
    }
}

/** 跟随 App 材质风格（soft / outlined / glass）与圆角的通用 miuix 卡片容器。 */
@Composable
fun OasisCard(
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit,
) {
    val config = LocalThemeConfig.current
    val accent = LocalAccentColor.current
    val isDark = LocalIsDarkTheme.current
    val shape = RoundedCornerShape(config.cardRadiusDp.dp)

    val bg = when (config.surfaceStyle) {
        "glass" -> if (isDark) Color(0xCC181C22) else Color(0xDDFFFFFF)
        "outlined" -> if (isDark) (if (config.amoledDark) Color.Black else Color(0xFF14181F)) else Color.White
        else -> if (isDark) (if (config.amoledDark) Color(0xFF0A0A0A) else Color(0xFF181C22)) else Color.White
    }
    val border = when (config.surfaceStyle) {
        "outlined" -> BorderStroke(1.dp, accent.copy(alpha = 0.35f))
        "glass" -> BorderStroke(1.dp, if (isDark) Color.White.copy(alpha = 0.18f) else Color.White.copy(alpha = 0.85f))
        else -> BorderStroke(0.6.dp, if (isDark) Color.White.copy(alpha = 0.08f) else Color.Black.copy(alpha = 0.05f))
    }

    Column(
        modifier = modifier
            .clip(shape)
            .background(bg)
            .border(border, shape)
            .padding(16.dp),
        content = content,
    )
}

@Composable
fun StatusBadge(text: String, color: Color) {
    Box(
        modifier = Modifier
            .clip(RoundedCornerShape(999.dp))
            .background(color.copy(alpha = 0.14f))
            .padding(horizontal = 8.dp, vertical = 2.dp),
    ) {
        Text(text = text, color = color, fontSize = 11.sp)
    }
}
