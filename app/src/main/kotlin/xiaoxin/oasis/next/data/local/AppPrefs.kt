package xiaoxin.oasis.next.data.local

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import xiaoxin.oasis.next.data.model.DeviceItem
import xiaoxin.oasis.next.data.model.SavedAccount
import xiaoxin.oasis.next.data.model.ThemeConfig
import xiaoxin.oasis.next.data.model.UserProfile
import xiaoxin.oasis.next.widget.OasisWidgetProvider
import xiaoxin.oasis.next.widget.WidgetPrefs

/**
 * 统一本地存储层：
 * 直接复用 `FlutterSharedPreferences` 及原有 `flutter.*` 键名，
 * 让从 Flutter v2.x 覆盖升级到 Compose v3.0.0 的用户保留全部登录态、设备与主题配置，
 * 同时与 `WidgetPrefs` / 小组件 / 磁贴 / 监测服务零延迟共享同一份数据。
 */
class AppPrefs(private val context: Context) {
    private val prefs: SharedPreferences =
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    companion object {
        private const val KEY_TOKEN = "flutter.user_token"
        private const val KEY_USER_DATA = "flutter.user_data"
        private const val KEY_ACCOUNTS = "flutter.saved_accounts_v1"
        private const val KEY_DEVICE_ID = "flutter.widget_device_id"
        private const val KEY_DEVICE_NAME = "flutter.widget_device_name"
        private const val KEY_DEVICES_JSON = "flutter.widget_devices_json"
        private const val KEY_ANTI_MISCLICK = "flutter.widget_anti_misclick"
        private const val KEY_LAST_BALANCE = "flutter.widget_last_balance"
        private const val KEY_THEME_MODE = "flutter.theme_mode"
        private const val KEY_AMOLED_DARK = "flutter.amoled_dark"
        private const val KEY_SEED_COLOR = "flutter.seed_color"
        private const val KEY_SURFACE_STYLE = "flutter.surface_style"
        private const val KEY_CARD_RADIUS = "flutter.card_radius"
        private const val KEY_CLIENT_VERSION = "flutter.spoof_client_version"
        private const val KEY_CUSTOM_CLIENT_VERSION = "flutter.custom_client_version"
        private const val KEY_LOW_BALANCE_THRESHOLD = "flutter.reminder_low_balance_threshold"
        private const val KEY_LOW_BALANCE_ENABLED = "flutter.reminder_low_balance_enabled"
        private const val KEY_SCORE_RISK_ACCEPTED = "flutter.score_risk_accepted_v1"
        private const val KEY_FLAGGED_ORDERS = "flutter.flagged_orders_v1"
        private const val DEFAULT_CLIENT_VERSION = "3.1.11"
        private const val DEFAULT_SEED_COLOR = 0xFF0284C7L
        private const val DOUBLE_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu"
    }

    var token: String
        get() = prefs.getString(KEY_TOKEN, null)?.trim().orEmpty()
        set(value) = prefs.edit().putString(KEY_TOKEN, value.trim()).apply()

    fun loadUser(): UserProfile {
        val raw = prefs.getString(KEY_USER_DATA, null) ?: return UserProfile()
        return runCatching {
            val obj = JSONObject(raw)
            UserProfile(
                id = obj.optString("id", ""),
                phone = obj.optString("phone", obj.optString("un", "")),
                username = obj.optString("username", obj.optString("name", "")),
                avatar = obj.optString("avatar", "").ifBlank { null },
            )
        }.getOrDefault(UserProfile())
    }

    fun saveUser(user: UserProfile) {
        val obj = JSONObject().apply {
            put("id", user.id)
            put("phone", user.phone)
            put("username", user.username)
            if (user.avatar != null) put("avatar", user.avatar)
        }
        prefs.edit().putString(KEY_USER_DATA, obj.toString()).apply()
    }

    fun clearSession() {
        prefs.edit().remove(KEY_TOKEN).remove(KEY_USER_DATA).apply()
        OasisWidgetProvider.refreshAll(context)
    }

    fun loadAccounts(): List<SavedAccount> {
        val raw = prefs.getString(KEY_ACCOUNTS, null) ?: return emptyList()
        return runCatching {
            val arr = JSONArray(raw)
            buildList {
                for (i in 0 until arr.length()) {
                    val o = arr.optJSONObject(i) ?: continue
                    val tk = o.optString("token", "")
                    if (tk.isBlank()) continue
                    add(
                        SavedAccount(
                            id = o.optString("id", ""),
                            phone = o.optString("phone", ""),
                            username = o.optString("username", ""),
                            token = tk,
                            lastUsedMs = o.optLong("lastUsedMs", 0L),
                        ),
                    )
                }
            }.sortedByDescending { it.lastUsedMs }
        }.getOrDefault(emptyList())
    }

    fun upsertAccount(user: UserProfile, token: String) {
        if (token.isBlank()) return
        val id = user.id.ifBlank { user.phone }
        val list = loadAccounts().toMutableList()
        list.removeAll { it.id == id || (user.phone.isNotBlank() && it.phone == user.phone) }
        list.add(
            0,
            SavedAccount(
                id = id,
                phone = user.phone,
                username = user.username,
                token = token,
                lastUsedMs = System.currentTimeMillis(),
            ),
        )
        saveAccounts(list)
    }

    fun removeAccount(id: String) {
        saveAccounts(loadAccounts().filterNot { it.id == id })
    }

    private fun saveAccounts(list: List<SavedAccount>) {
        val arr = JSONArray()
        list.forEach { a ->
            arr.put(
                JSONObject().apply {
                    put("id", a.id)
                    put("phone", a.phone)
                    put("username", a.username)
                    put("token", a.token)
                    put("lastUsedMs", a.lastUsedMs)
                },
            )
        }
        prefs.edit().putString(KEY_ACCOUNTS, arr.toString()).apply()
    }

    fun syncDevicesToWidget(devices: List<DeviceItem>) {
        val arr = JSONArray()
        devices.forEach { d ->
            arr.put(
                JSONObject().apply {
                    put("id", d.id)
                    put("name", d.name)
                    put("location", d.location)
                    put("online", d.online)
                },
            )
        }
        val editor = prefs.edit().putString(KEY_DEVICES_JSON, arr.toString())
        val first = devices.firstOrNull()
        if (prefs.getString(KEY_DEVICE_ID, null).isNullOrBlank() && first != null) {
            editor.putString(KEY_DEVICE_ID, first.id)
            editor.putString(KEY_DEVICE_NAME, first.name)
        }
        editor.apply()
        OasisWidgetProvider.refreshAll(context)
    }

    fun setDefaultWidgetDevice(device: DeviceItem) {
        prefs.edit()
            .putString(KEY_DEVICE_ID, device.id)
            .putString(KEY_DEVICE_NAME, device.name)
            .apply()
        OasisWidgetProvider.refreshAll(context)
    }

    fun defaultWidgetDeviceId(): String =
        prefs.getString(KEY_DEVICE_ID, null)?.trim().orEmpty()

    var antiMisclick: Boolean
        get() = prefs.getBoolean(KEY_ANTI_MISCLICK, false)
        set(value) {
            prefs.edit().putBoolean(KEY_ANTI_MISCLICK, value).apply()
            WidgetPrefs.clearPendingConfirm(context)
            OasisWidgetProvider.refreshAll(context)
        }

    fun saveLastBalance(balance: Double) {
        prefs.edit().putString(KEY_LAST_BALANCE, "%.2f".format(balance)).apply()
    }

    fun loadThemeConfig(): ThemeConfig {
        val seedLong = try {
            prefs.getLong(KEY_SEED_COLOR, DEFAULT_SEED_COLOR)
        } catch (_: ClassCastException) {
            prefs.getInt(KEY_SEED_COLOR, DEFAULT_SEED_COLOR.toInt()).toLong()
        }
        val radius = readDouble(KEY_CARD_RADIUS, 18.0).toFloat().coerceIn(10f, 26f)
        return ThemeConfig(
            mode = prefs.getString(KEY_THEME_MODE, "system") ?: "system",
            amoledDark = prefs.getBoolean(KEY_AMOLED_DARK, false),
            seedColor = (seedLong or 0xFF000000L).toInt(),
            surfaceStyle = prefs.getString(KEY_SURFACE_STYLE, "soft") ?: "soft",
            cardRadiusDp = radius,
        )
    }

    fun saveThemeConfig(config: ThemeConfig) {
        prefs.edit()
            .putString(KEY_THEME_MODE, config.mode)
            .putBoolean(KEY_AMOLED_DARK, config.amoledDark)
            .putLong(KEY_SEED_COLOR, config.seedColor.toLong())
            .putString(KEY_SURFACE_STYLE, config.surfaceStyle)
            .putString(KEY_CARD_RADIUS, "$DOUBLE_PREFIX${config.cardRadiusDp}")
            .apply()
        OasisWidgetProvider.refreshAll(context)
    }

    var customClientVersion: String
        get() = prefs.getString(KEY_CUSTOM_CLIENT_VERSION, null)?.trim().orEmpty()
        set(value) {
            val v = value.trim()
            val ed = prefs.edit()
            if (v.isEmpty()) ed.remove(KEY_CUSTOM_CLIENT_VERSION) else ed.putString(KEY_CUSTOM_CLIENT_VERSION, v)
            ed.apply()
        }

    var cachedClientVersion: String
        get() = prefs.getString(KEY_CLIENT_VERSION, null)?.trim().orEmpty()
        set(value) = prefs.edit().putString(KEY_CLIENT_VERSION, value.trim()).apply()

    val effectiveClientVersion: String
        get() = customClientVersion.ifBlank { cachedClientVersion.ifBlank { DEFAULT_CLIENT_VERSION } }

    var lowBalanceEnabled: Boolean
        get() = prefs.getBoolean(KEY_LOW_BALANCE_ENABLED, true)
        set(value) = prefs.edit().putBoolean(KEY_LOW_BALANCE_ENABLED, value).apply()

    var lowBalanceThreshold: Double
        get() = readDouble(KEY_LOW_BALANCE_THRESHOLD, 5.0)
        set(value) = prefs.edit().putString(KEY_LOW_BALANCE_THRESHOLD, "$DOUBLE_PREFIX$value").apply()

    var scoreRiskAccepted: Boolean
        get() = prefs.getBoolean(KEY_SCORE_RISK_ACCEPTED, false)
        set(value) = prefs.edit().putBoolean(KEY_SCORE_RISK_ACCEPTED, value).apply()

    fun loadFlaggedOrderIds(): Set<String> {
        val raw = prefs.getString(KEY_FLAGGED_ORDERS, null) ?: return emptySet()
        return runCatching {
            val arr = JSONArray(raw)
            buildSet {
                for (i in 0 until arr.length()) {
                    val v = arr.optString(i, "")
                    if (v.isNotBlank()) add(v)
                }
            }
        }.getOrDefault(emptySet())
    }

    fun saveFlaggedOrderIds(ids: Set<String>) {
        val arr = JSONArray()
        ids.forEach { arr.put(it) }
        prefs.edit().putString(KEY_FLAGGED_ORDERS, arr.toString()).apply()
    }

    private fun readDouble(key: String, fallback: Double): Double {
        val raw = prefs.getString(key, null) ?: return fallback
        val text = if (raw.startsWith(DOUBLE_PREFIX)) raw.substring(DOUBLE_PREFIX.length) else raw
        return text.toDoubleOrNull()?.takeIf { it.isFinite() && it >= 0 } ?: fallback
    }
}
