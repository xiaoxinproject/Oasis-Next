package xiaoxin.oasis.next.widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.widget.Toast

/**
 * 适配主流国产安卓系统（HyperOS / MIUI / ColorOS / OriginOS / HarmonyOS）的桌面小部件添加助手。
 */
object WidgetPinHelper {
    private const val FALLBACK_HINT = "请在桌面空白处长按 → 小组件 → 搜索「Oasis-Next」添加"

    fun requestPin(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context) ?: run {
            showHint(context)
            return false
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            showHint(context)
            return false
        }
        val provider = ComponentName(context, OasisWidgetProvider::class.java)
        return try {
            if (manager.isRequestPinAppWidgetSupported) {
                val ok = manager.requestPinAppWidget(provider, null, null)
                if (!ok) showHint(context)
                ok
            } else {
                showHint(context)
                false
            }
        } catch (_: Exception) {
            showHint(context)
            false
        }
    }

    private fun showHint(context: Context) {
        Toast.makeText(context, FALLBACK_HINT, Toast.LENGTH_LONG).show()
    }
}
