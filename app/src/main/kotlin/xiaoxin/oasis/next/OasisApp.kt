package xiaoxin.oasis.next

import android.app.Application
import xiaoxin.oasis.next.data.local.AppPrefs
import xiaoxin.oasis.next.data.remote.OasisClient

/** 应用入口：持有共享的本地存储与网络客户端实例（小组件/磁贴共享同一份偏好文件）。 */
class OasisApp : Application() {
    lateinit var prefs: AppPrefs
        private set

    lateinit var client: OasisClient
        private set

    override fun onCreate() {
        super.onCreate()
        prefs = AppPrefs(this)
        client = OasisClient(prefs)
    }
}
