package xiaoxin.oasis.next.widget

import android.content.Context
import android.content.SharedPreferences
import io.flutter.plugin.common.MethodCall
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodChannel
import xiaoxin.oasis.next.MainActivity
import xiaoxin.oasis.next.R

/**
 * Dart ↔ 原生 的桥：同步设备列表、主题材质、请求固定小部件到桌面。
 */
class WidgetBridge(private val context: Context, private val channel: MethodChannel) :
    MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "xiaoxin.oasis.next/widget"
    }

    private val prefs: SharedPreferences =
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "syncDevice" -> {
                val deviceId = call.argument<String>("deviceId").orEmpty()
                val deviceName = call.argument<String>("deviceName").orEmpty()
                prefs.edit()
                    .putString("flutter.widget_device_id", deviceId)
                    .putString("flutter.widget_device_name", deviceName)
                    .apply()
                OasisWidgetProvider.refreshAll(context)
                result.success(true)
            }
            "syncDevices" -> {
                val devicesJson = call.argument<String>("devicesJson").orEmpty()
                prefs.edit()
                    .putString("flutter.widget_devices_json", devicesJson)
                    .apply()
                OasisWidgetProvider.refreshAll(context)
                result.success(true)
            }
            "pinWidget" -> {
                result.success(WidgetPinHelper.requestPin(context))
            }
            "clearDevice" -> {
                prefs.edit()
                    .remove("flutter.widget_device_id")
                    .remove("flutter.widget_device_name")
                    .remove("flutter.widget_devices_json")
                    .remove("flutter.widget_active_index")
                    .apply()
                OasisWidgetProvider.refreshAll(context)
                result.success(true)
            }
            "refreshWidgets" -> {
                OasisWidgetProvider.refreshAll(context)
                result.success(true)
            }
            "startDefaultDevice" -> {
                val code = WaterMonitorService.startDefaultDevice(context)
                result.success(code)
            }
            "isMonitoring" -> result.success(WaterMonitorService.isMonitoring())
            "stopMonitoring" -> {
                WaterMonitorService.requestStop(context)
                result.success(true)
            }
            "syncWalletBalance" -> {
                val balance = call.argument<String>("balance").orEmpty()
                WidgetPrefs.setLastBalance(context, balance)
                result.success(true)
            }
            "setAntiMisclick" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                prefs.edit().putBoolean("flutter.widget_anti_misclick", enabled).apply()
                WidgetPrefs.clearPendingConfirm(context)
                OasisWidgetProvider.refreshAll(context)
                result.success(true)
            }
            "showLocalNotification" -> {
                val id = call.argument<Int>("id") ?: 5100
                val title = call.argument<String>("title").orEmpty()
                val body = call.argument<String>("body").orEmpty()
                val channelId = "oasis_general_alerts"
                val manager = context.getSystemService(NotificationManager::class.java)
                if (manager != null) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                        manager.getNotificationChannel(channelId) == null
                    ) {
                        manager.createNotificationChannel(
                            NotificationChannel(
                                channelId,
                                "提醒与预警",
                                NotificationManager.IMPORTANCE_DEFAULT,
                            ).apply {
                                description = "低余额提醒、洗衣/吹风倒计时等本地通知"
                            },
                        )
                    }
                    val contentIntent = PendingIntent.getActivity(
                        context,
                        id,
                        Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                        },
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    val notification = NotificationCompat.Builder(context, channelId)
                        .setSmallIcon(R.drawable.ic_water_drop)
                        .setContentTitle(title)
                        .setContentText(body)
                        .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                        .setContentIntent(contentIntent)
                        .setAutoCancel(true)
                        .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                        .build()
                    manager.notify(id, notification)
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }
}
