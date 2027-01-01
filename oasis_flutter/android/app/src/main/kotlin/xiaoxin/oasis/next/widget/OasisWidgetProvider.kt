package xiaoxin.oasis.next.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.graphics.ColorUtils
import xiaoxin.oasis.next.MainActivity
import xiaoxin.oasis.next.R

/**
 * Oasis-Next 统一 4×1 长条形桌面小部件：
 * - 实时同步 App 设置中的主题模式、OLED 纯黑、主色与材质（soft / outlined / glass / cardRadius）；
 * - 支持多设备在卡片内点击极简小圆点切换，配合 ViewFlipper 纵向滑动淡入淡出动画；
 * - 按钮采用原生 ripple 微动画，一键启动/停止接水。
 */
class OasisWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_START = "xiaoxin.oasis.next.widget.ACTION_WIDGET_START"
        const val ACTION_STOP = "xiaoxin.oasis.next.widget.ACTION_WIDGET_STOP"
        const val ACTION_NEXT_DEVICE = "xiaoxin.oasis.next.widget.ACTION_NEXT_DEVICE"

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(
                ComponentName(context, OasisWidgetProvider::class.java),
            ) ?: return
            if (ids.isEmpty()) return
            val views = buildViews(context, status = null, animateSwitch = false)
            manager.updateAppWidget(ids, views)
        }

        fun updateStatus(context: Context, status: String) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(
                ComponentName(context, OasisWidgetProvider::class.java),
            ) ?: return
            if (ids.isEmpty()) return
            val views = buildViews(context, status = status, animateSwitch = false)
            manager.updateAppWidget(ids, views)
        }

        fun buildViews(
            context: Context,
            status: String? = null,
            animateSwitch: Boolean = false,
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_water)
            val theme = WidgetPrefs.themeStyle(context)
            val devices = WidgetPrefs.devices(context)
            val ready = WidgetPrefs.token(context).isNotEmpty() && devices.isNotEmpty()
            val monitoring = WaterMonitorService.isMonitoring()

            // 1. 渲染与 App 主题 & 材质匹配的卡片背景、图标底色与按钮底色
            val density = context.resources.displayMetrics.density
            views.setImageViewBitmap(
                R.id.widget_bg_image,
                renderCardBackground(theme, density),
            )

            val iconBgColor = if (monitoring) {
                ColorUtils.setAlphaComponent(theme.seedColor, if (theme.isDark) 72 else 46)
            } else {
                ColorUtils.setAlphaComponent(theme.seedColor, if (theme.isDark) 50 else 28)
            }
            views.setImageViewBitmap(
                R.id.widget_icon_bg,
                renderRoundedRectBitmap(38, 38, 12f, iconBgColor, 0, 0f, density),
            )
            views.setInt(R.id.widget_icon, "setColorFilter", theme.seedColor)

            // 2. 点击左侧图标打开 App
            val openAppIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPending = PendingIntent.getActivity(
                context,
                100,
                openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_icon_area, openAppPending)
            views.setOnClickPendingIntent(android.R.id.background, openAppPending)

            // 3. 文字色彩与主题一致
            val titleColor = if (theme.isDark) Color.parseColor("#F1F5F9") else Color.parseColor("#0F172A")
            val mutedColor = if (theme.isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
            val onlineColor = if (theme.isDark) Color.parseColor("#4ADE80") else Color.parseColor("#16A34A")

            if (!ready) {
                views.setViewVisibility(R.id.dots_container, View.GONE)
                bindSlotText(
                    views,
                    slot = WidgetPrefs.currentFlipperSlot(context),
                    title = context.getString(R.string.widget_title),
                    subtitle = status ?: context.getString(R.string.widget_status_unconfigured),
                    titleColor = titleColor,
                    subtitleColor = mutedColor,
                )
                views.setImageViewBitmap(
                    R.id.btn_action_bg,
                    renderRoundedRectBitmap(76, 34, 17f, theme.seedColor, 0, 0f, density),
                )
                views.setTextViewText(R.id.btn_action, "设置")
                views.setOnClickPendingIntent(R.id.btn_action, openAppPending)
                views.setOnClickPendingIntent(R.id.btn_action_container, openAppPending)
                return views
            }

            val activeIdx = WidgetPrefs.activeIndex(context, devices.size)
            val device = devices[activeIdx]

            val subtitleText = when {
                status != null -> status
                monitoring -> "接水中 · 监测中"
                device.location.isNotEmpty() && device.online -> "${device.location} · ● 在线"
                device.location.isNotEmpty() -> "${device.location} · 离线"
                device.online -> "● 在线"
                else -> "离线"
            }
            val subtitleColor = when {
                monitoring -> theme.seedColor
                status == null && device.online -> if (device.location.isEmpty()) onlineColor else mutedColor
                else -> mutedColor
            }

            val targetSlot = if (animateSwitch) {
                WidgetPrefs.toggleFlipperSlot(context)
            } else {
                WidgetPrefs.currentFlipperSlot(context)
            }
            bindSlotText(views, targetSlot, device.name, subtitleText, titleColor, subtitleColor)
            if (animateSwitch) {
                views.showNext(R.id.device_flipper)
            } else {
                // 非动画刷新时强制对齐当前槽位，防止桌面重建 RemoteViews 后显示旧槽位或空白
                views.setInt(R.id.device_flipper, "setDisplayedChild", targetSlot)
            }

            // 4. 极简圆点指示器（仅多设备时显示）
            if (devices.size > 1) {
                views.setViewVisibility(R.id.dots_container, View.VISIBLE)
                val dotCount = devices.size.coerceAtMost(3)
                val activeDotIdx = if (devices.size <= 3) activeIdx else (activeIdx % 3)
                val inactiveDotColor = if (theme.isDark) {
                    Color.parseColor("#64748B")
                } else {
                    Color.parseColor("#94A3B8")
                }
                val dotIds = intArrayOf(R.id.dot_0, R.id.dot_1, R.id.dot_2)
                for (i in dotIds.indices) {
                    if (i < dotCount) {
                        views.setViewVisibility(dotIds[i], View.VISIBLE)
                        val isCur = i == activeDotIdx
                        views.setImageViewBitmap(
                            dotIds[i],
                            renderDotBitmap(if (isCur) theme.seedColor else inactiveDotColor, isCur, density),
                        )
                    } else {
                        views.setViewVisibility(dotIds[i], View.GONE)
                    }
                }

                val nextIntent = Intent(context, OasisWidgetProvider::class.java).apply {
                    action = ACTION_NEXT_DEVICE
                }
                val nextPending = PendingIntent.getBroadcast(
                    context,
                    300,
                    nextIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                // 全覆盖绑定：确保设备名称、副标题、槽位容器、上下留白与圆点任意位置均可切换设备
                views.setOnClickPendingIntent(R.id.device_switch_area, nextPending)
                views.setOnClickPendingIntent(R.id.device_flipper, nextPending)
                views.setOnClickPendingIntent(R.id.device_slot_0, nextPending)
                views.setOnClickPendingIntent(R.id.device_slot_1, nextPending)
                views.setOnClickPendingIntent(R.id.device_title_0, nextPending)
                views.setOnClickPendingIntent(R.id.device_subtitle_0, nextPending)
                views.setOnClickPendingIntent(R.id.device_title_1, nextPending)
                views.setOnClickPendingIntent(R.id.device_subtitle_1, nextPending)
                views.setOnClickPendingIntent(R.id.dots_container, nextPending)
            } else {
                views.setViewVisibility(R.id.dots_container, View.GONE)
                views.setOnClickPendingIntent(R.id.device_switch_area, openAppPending)
                views.setOnClickPendingIntent(R.id.device_flipper, openAppPending)
                views.setOnClickPendingIntent(R.id.device_slot_0, openAppPending)
                views.setOnClickPendingIntent(R.id.device_slot_1, openAppPending)
                views.setOnClickPendingIntent(R.id.device_title_0, openAppPending)
                views.setOnClickPendingIntent(R.id.device_subtitle_0, openAppPending)
                views.setOnClickPendingIntent(R.id.device_title_1, openAppPending)
                views.setOnClickPendingIntent(R.id.device_subtitle_1, openAppPending)
            }

            // 5. 右侧动作按钮（启动 / 防误触二次确认 / 停止）
            val awaitingConfirm = !monitoring &&
                WidgetPrefs.antiMisclick(context) &&
                WidgetPrefs.isAwaitingConfirm(context)
            val actionColor = when {
                monitoring -> Color.parseColor("#E53935")
                awaitingConfirm -> Color.parseColor("#F59E0B")
                else -> theme.seedColor
            }
            views.setImageViewBitmap(
                R.id.btn_action_bg,
                renderRoundedRectBitmap(76, 34, 17f, actionColor, 0, 0f, density),
            )
            val btnLabel = when {
                monitoring -> "■ 停止"
                awaitingConfirm -> "确认?"
                else -> "▶ 启动"
            }
            views.setTextViewText(R.id.btn_action, btnLabel)

            val actionIntent = Intent(context, OasisWidgetProvider::class.java).apply {
                action = if (monitoring) ACTION_STOP else ACTION_START
            }
            val actionPending = PendingIntent.getBroadcast(
                context,
                if (monitoring) 201 else 200,
                actionIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.btn_action, actionPending)
            views.setOnClickPendingIntent(R.id.btn_action_container, actionPending)

            return views
        }

        private fun bindSlotText(
            views: RemoteViews,
            slot: Int,
            title: String,
            subtitle: String,
            titleColor: Int,
            subtitleColor: Int,
        ) {
            val titleId = if (slot == 0) R.id.device_title_0 else R.id.device_title_1
            val subId = if (slot == 0) R.id.device_subtitle_0 else R.id.device_subtitle_1
            views.setTextViewText(titleId, title)
            views.setTextColor(titleId, titleColor)
            views.setTextViewText(subId, subtitle)
            views.setTextColor(subId, subtitleColor)
        }

        /** 根据 App 主题和材质风格渲染卡片圆角背景图。 */
        private fun renderCardBackground(theme: WidgetThemeStyle, density: Float): Bitmap {
            val wDp = 320
            val hDp = 64
            val fillColor: Int
            val strokeColor: Int
            val strokeWidthDp: Float

            when (theme.surfaceStyle) {
                "glass" -> {
                    fillColor = when {
                        theme.amoledDark -> Color.parseColor("#DD05070A")
                        theme.isDark -> Color.parseColor("#CC161B22")
                        else -> Color.parseColor("#DDF8FAFC")
                    }
                    strokeColor = if (theme.isDark) {
                        Color.parseColor("#44FFFFFF")
                    } else {
                        Color.parseColor("#AAFFFFFF")
                    }
                    strokeWidthDp = 1.2f
                }
                "outlined" -> {
                    fillColor = when {
                        theme.amoledDark -> Color.parseColor("#FF000000")
                        theme.isDark -> Color.parseColor("#FF14181F")
                        else -> Color.parseColor("#FFFFFFFF")
                    }
                    strokeColor = if (theme.isDark) {
                        ColorUtils.setAlphaComponent(theme.seedColor, 95)
                    } else {
                        ColorUtils.setAlphaComponent(theme.seedColor, 85)
                    }
                    strokeWidthDp = 1.25f
                }
                else -> { // soft
                    fillColor = when {
                        theme.amoledDark -> Color.parseColor("#FF000000")
                        theme.isDark -> Color.parseColor("#F0181C24")
                        else -> Color.parseColor("#F5FFFFFF")
                    }
                    strokeColor = if (theme.isDark) {
                        Color.parseColor("#1FFFFFFF")
                    } else {
                        Color.parseColor("#140F172A")
                    }
                    strokeWidthDp = 0.8f
                }
            }

            return renderRoundedRectBitmap(
                wDp,
                hDp,
                theme.cardRadiusDp,
                fillColor,
                strokeColor,
                strokeWidthDp,
                density,
            )
        }

        private fun renderRoundedRectBitmap(
            widthDp: Int,
            heightDp: Int,
            radiusDp: Float,
            fillColor: Int,
            strokeColor: Int,
            strokeWidthDp: Float,
            density: Float,
        ): Bitmap {
            val scale = density.coerceIn(1.5f, 3f)
            val w = (widthDp * scale).toInt().coerceAtLeast(16)
            val h = (heightDp * scale).toInt().coerceAtLeast(16)
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            val strokePx = strokeWidthDp * scale
            val half = strokePx / 2f
            val rect = RectF(half, half, w - half, h - half)
            val r = radiusDp * scale

            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = fillColor
                style = Paint.Style.FILL
            }
            canvas.drawRoundRect(rect, r, r, fillPaint)

            if (strokeColor != 0 && strokePx > 0f) {
                val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = strokeColor
                    style = Paint.Style.STROKE
                    strokeWidth = strokePx
                }
                canvas.drawRoundRect(rect, r, r, strokePaint)
            }
            return bmp
        }

        private fun renderDotBitmap(color: Int, active: Boolean, density: Float): Bitmap {
            val size = (8 * density.coerceIn(1.5f, 3f)).toInt().coerceAtLeast(8)
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                this.color = color
                style = Paint.Style.FILL
            }
            val radius = if (active) size * 0.44f else size * 0.34f
            canvas.drawCircle(size / 2f, size / 2f, radius, paint)
            return bmp
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        if (appWidgetIds.isEmpty()) return
        appWidgetManager.updateAppWidget(
            appWidgetIds,
            buildViews(context, status = null, animateSwitch = false),
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        Log.i("OasisWater", "widget onReceive action=${intent.action}")
        when (intent.action) {
            ACTION_NEXT_DEVICE -> {
                val devices = WidgetPrefs.devices(context)
                if (devices.size > 1) {
                    val next = (WidgetPrefs.activeIndex(context, devices.size) + 1) % devices.size
                    WidgetPrefs.setActiveIndex(context, next)
                    val manager = AppWidgetManager.getInstance(context) ?: return
                    val ids = manager.getAppWidgetIds(
                        ComponentName(context, OasisWidgetProvider::class.java),
                    ) ?: return
                    if (ids.isNotEmpty()) {
                        manager.updateAppWidget(
                            ids,
                            buildViews(context, status = null, animateSwitch = true),
                        )
                    }
                }
            }
            ACTION_STOP -> {
                WaterMonitorService.requestStop(context)
                updateStatus(context, "正在停止…")
            }
            ACTION_START -> {
                val extraDid = intent.getStringExtra("extra_device_id")?.trim().orEmpty()
                val deviceId = if (extraDid.isNotEmpty()) extraDid else WidgetPrefs.deviceId(context)
                if (deviceId.isEmpty()) {
                    updateStatus(context, context.getString(R.string.widget_status_unconfigured))
                    return
                }
                if (extraDid.isEmpty() && WidgetPrefs.antiMisclick(context) && !WidgetPrefs.isAwaitingConfirm(context)) {
                    WidgetPrefs.setPendingConfirm(context)
                    updateStatus(context, "防误触：3 秒内再点一次启动")
                    return
                }
                WidgetPrefs.clearPendingConfirm(context)
                when (WaterMonitorService.start(context, deviceId)) {
                    WaterMonitorService.RESULT_STARTED ->
                        updateStatus(context, "设备启动中…")
                    WaterMonitorService.RESULT_ALREADY_RUNNING ->
                        updateStatus(context, "接水中 · 监测中")
                    WaterMonitorService.RESULT_NOT_READY ->
                        updateStatus(context, context.getString(R.string.widget_status_unconfigured))
                    else ->
                        updateStatus(context, "启动失败，请重试")
                }
            }
            else -> super.onReceive(context, intent)
        }
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        refreshAll(context)
    }
}