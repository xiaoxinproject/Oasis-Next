package xiaoxin.oasis.next.widget

import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import org.json.JSONArray
import org.json.JSONObject

data class WidgetDeviceItem(
    val id: String,
    val name: String,
    val location: String,
    val online: Boolean,
)

data class WidgetThemeStyle(
    val isDark: Boolean,
    val amoledDark: Boolean,
    val seedColor: Int,
    val surfaceStyle: String, // "soft" | "outlined" | "glass"
    val cardRadiusDp: Float,
)

/**
 * 原生层读取 Dart 侧状态（登录态、多设备列表、外观主题与材质）。
 *
 * Flutter 的 shared_preferences 插件在 Android 上是 `FlutterSharedPreferences`，
 * 键名带 `flutter.` 前缀。
 */
object WidgetPrefs {
    private const val PREFS_NAME = "FlutterSharedPreferences"

    private const val KEY_TOKEN = "flutter.user_token"
    private const val KEY_USER_DATA = "flutter.user_data"
    private const val KEY_DEVICE_ID = "flutter.widget_device_id"
    private const val KEY_DEVICE_NAME = "flutter.widget_device_name"
    private const val KEY_DEVICES_JSON = "flutter.widget_devices_json"
    private const val KEY_ACTIVE_INDEX = "flutter.widget_active_index"
    private const val KEY_FLIPPER_SLOT = "flutter.widget_flipper_slot"
    private const val KEY_ANTI_MISCLICK = "flutter.widget_anti_misclick"
    private const val KEY_PENDING_CONFIRM_AT = "flutter.widget_pending_confirm_at"
    private const val KEY_LAST_BALANCE = "flutter.widget_last_balance"
    private const val KEY_CLIENT_VERSION = "flutter.spoof_client_version"
    private const val DEFAULT_CLIENT_VERSION = "3.1.11"
    private const val KEY_ESTIMATE_VISIBLE = "flutter.water_estimate_visible"
    private const val KEY_ESTIMATE_AMOUNT = "flutter.water_estimate_amount_yuan"
    private const val KEY_ESTIMATE_VOLUME = "flutter.water_estimate_volume_ml"

    // 与 ThemeProvider 保持完全一致的键名
    private const val KEY_THEME_MODE = "flutter.theme_mode"
    private const val KEY_AMOLED_DARK = "flutter.amoled_dark"
    private const val KEY_SEED_COLOR = "flutter.seed_color"
    private const val KEY_SURFACE_STYLE = "flutter.surface_style"
    private const val KEY_CARD_RADIUS = "flutter.card_radius"
    private const val DEFAULT_SEED_COLOR = 0xFF0284C7.toInt()

    private const val DOUBLE_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun token(context: Context): String =
        prefs(context).getString(KEY_TOKEN, null)?.trim().orEmpty()

    fun uid(context: Context): String {
        val raw = prefs(context).getString(KEY_USER_DATA, null) ?: return ""
        return try {
            JSONObject(raw).optString("id", "")
        } catch (_: Exception) {
            ""
        }
    }

    /** 读取已同步的多设备列表；为空时回退到单默认设备。 */
    fun devices(context: Context): List<WidgetDeviceItem> {
        val raw = prefs(context).getString(KEY_DEVICES_JSON, null)
        if (!raw.isNullOrBlank()) {
            try {
                val arr = JSONArray(raw)
                val list = mutableListOf<WidgetDeviceItem>()
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val id = obj.optString("id", "").trim()
                    if (id.isEmpty()) continue
                    list.add(
                        WidgetDeviceItem(
                            id = id,
                            name = obj.optString("name", "").trim().ifEmpty { "设备 ${id.takeLast(4)}" },
                            location = obj.optString("location", "").trim(),
                            online = obj.optBoolean("online", true),
                        )
                    )
                }
                if (list.isNotEmpty()) return list
            } catch (_: Exception) {
                // 忽略解析异常，回退到默认设备
            }
        }
        val singleId = prefs(context).getString(KEY_DEVICE_ID, null)?.trim().orEmpty()
        if (singleId.isEmpty()) return emptyList()
        return listOf(
            WidgetDeviceItem(
                id = singleId,
                name = deviceName(context),
                location = "",
                online = true,
            )
        )
    }

    fun activeIndex(context: Context, total: Int): Int {
        if (total <= 0) return 0
        val idx = prefs(context).getInt(KEY_ACTIVE_INDEX, 0)
        return ((idx % total) + total) % total
    }

    fun setActiveIndex(context: Context, index: Int) {
        prefs(context).edit().putInt(KEY_ACTIVE_INDEX, index).apply()
    }

    fun currentFlipperSlot(context: Context): Int =
        prefs(context).getInt(KEY_FLIPPER_SLOT, 0) and 1

    fun toggleFlipperSlot(context: Context): Int {
        val next = (currentFlipperSlot(context) + 1) and 1
        prefs(context).edit().putInt(KEY_FLIPPER_SLOT, next).apply()
        return next
    }

    fun activeDevice(context: Context): WidgetDeviceItem? {
        val list = devices(context)
        if (list.isEmpty()) return null
        return list[activeIndex(context, list.size)]
    }

    fun deviceId(context: Context): String {
        val active = activeDevice(context)
        if (active != null) return active.id
        return prefs(context).getString(KEY_DEVICE_ID, null)?.trim().orEmpty()
    }

    fun deviceName(context: Context): String {
        val name = prefs(context).getString(KEY_DEVICE_NAME, null)?.trim().orEmpty()
        if (name.isNotEmpty()) return name
        val id = prefs(context).getString(KEY_DEVICE_ID, null)?.trim().orEmpty()
        return if (id.length > 6) "设备 ${id.takeLast(6)}" else "已选设备"
    }

    fun isReady(context: Context): Boolean =
        token(context).isNotEmpty() && deviceId(context).isNotEmpty()

    /** 读取 App 设置里的主题与材质配置。 */
    fun themeStyle(context: Context): WidgetThemeStyle {
        val p = prefs(context)
        val mode = p.getString(KEY_THEME_MODE, "system") ?: "system"
        val systemDark = (context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val isDark = when (mode) {
            "light" -> false
            "dark" -> true
            else -> systemDark
        }
        val amoled = isDark && p.getBoolean(KEY_AMOLED_DARK, false)
        val seedLong = try {
            p.getLong(KEY_SEED_COLOR, DEFAULT_SEED_COLOR.toLong())
        } catch (_: ClassCastException) {
            p.getInt(KEY_SEED_COLOR, DEFAULT_SEED_COLOR).toLong()
        }
        val seedColor = (seedLong or 0xFF000000L).toInt()
        val surface = p.getString(KEY_SURFACE_STYLE, "soft") ?: "soft"
        val radius = readDouble(p, KEY_CARD_RADIUS, 18.0).toFloat().coerceIn(10f, 26f)
        return WidgetThemeStyle(
            isDark = isDark,
            amoledDark = amoled,
            seedColor = seedColor,
            surfaceStyle = surface,
            cardRadiusDp = radius,
        )
    }

    fun clientVersion(context: Context): String {
        val cached = prefs(context).getString(KEY_CLIENT_VERSION, null)?.trim().orEmpty()
        return if (cached.isEmpty()) DEFAULT_CLIENT_VERSION else cached
    }

    fun estimateVisible(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ESTIMATE_VISIBLE, true)

    private fun readDouble(p: SharedPreferences, key: String, fallback: Double): Double {
        val raw = p.getString(key, null) ?: return fallback
        val text = if (raw.startsWith(DOUBLE_PREFIX)) raw.substring(DOUBLE_PREFIX.length) else raw
        return text.toDoubleOrNull()?.takeIf { it.isFinite() && it > 0 } ?: fallback
    }

    fun millilitresPerYuan(context: Context): Double {
        val p = prefs(context)
        val amount = readDouble(p, KEY_ESTIMATE_AMOUNT, 0.16)
        val volume = readDouble(p, KEY_ESTIMATE_VOLUME, 500.0)
        return volume / amount
    }

    fun antiMisclick(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ANTI_MISCLICK, false)

    fun setPendingConfirm(context: Context) {
        prefs(context).edit().putLong(KEY_PENDING_CONFIRM_AT, System.currentTimeMillis()).apply()
    }

    fun clearPendingConfirm(context: Context) {
        prefs(context).edit().remove(KEY_PENDING_CONFIRM_AT).apply()
    }

    fun isAwaitingConfirm(context: Context, windowMs: Long = 3500L): Boolean {
        val ts = prefs(context).getLong(KEY_PENDING_CONFIRM_AT, 0L)
        if (ts <= 0L) return false
        return (System.currentTimeMillis() - ts) in 0..windowMs
    }

    fun lastBalance(context: Context): String =
        prefs(context).getString(KEY_LAST_BALANCE, null)?.trim().orEmpty()

    fun setLastBalance(context: Context, balance: String) {
        prefs(context).edit().putString(KEY_LAST_BALANCE, balance.trim()).apply()
    }

    fun notifyWidgets(context: Context) {
        OasisWidgetProvider.refreshAll(context)
    }
}
